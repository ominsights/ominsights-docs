# Context Engine — Architecture Deep Dive

> **Version:** 1.5.0
> **Last Updated:** May 2026
> **Status:** LIVE — Tier 1 cache, KB two-pass, execution policy, typed envelopes, execution warnings  
> **Note:** Current-state behavior is described as live. Proposed upgrades are marked **DESIGN TARGET**.

---

## Overview

The Context Engine is the AI brain of OmInsights. It processes every user query through a 3-phase pipeline, manages conversation memory, orchestrates tool execution via MCP Server, and builds domain-aware prompts.

**Entry point:** `context_engine/app.py` (FastAPI)  
**Main orchestrator:** `context_engine/pipeline/orchestrator.py` (`ContextEnginePipelineOrchestrator`)
**Port:** 8000

---

## Pipeline Architecture

```
Request → CacheInterceptor (Phase 0)
              │
              ├─ Layer 2: Dedup Guard → Exact Match → Hit? Return (< 1ms)
              ├─ Tier 2: Session Semantic Cache → Hit? Skip Phase 1, LLM only
              │
              └─ Miss → ContextEnginePipelineOrchestrator
                              │
                        ┌─────┴─────┐
                        │ PRE-LLM   │  Phase 1: Context planning + loading
                        │ Phase     │  5A: Deterministic detector (query type, signals)
                        │           │  5B: Conditional loading (session, cross-session, KB)
                        │           │  5C: Optional LLM refinement + effective query
                        │           │  5D: MCP context assembly
                        │           │  5E: Tool execution (with Layer 1 cache)
                        │           │  5F: Prompt assembly (plan-driven budgets)
                        └─────┬─────┘
                              │
                        ┌─────┴─────┐
                        │ LLM       │  Phase 2: Pass 1 — document analysis + response
                        │ Phase     │  (Layer 0 prefix cache, policy.max_response_tokens)
                        └─────┬─────┘
                              │
                        ┌─────┴─────┐
                        │ KB REFINE │  Phase 2.5: Pass 2 — reformat using KB template
                        │ (cond.)   │  (only when user selected KB templates)
                        └─────┬─────┘
                              │
                        ┌─────┴─────┐
                        │ POST-LLM  │  Phase 3: Persist memory, track KB usage
                        │ (async)   │
                        └───────────┘
                              │
                        Return response + context_strategy + execution_warnings
```

All phases are injectable via protocols (dependency inversion). Swap implementations without changing the orchestrator.

---

## Phase 1: PRE-LLM

**File:** `phases/pre_llm/default_pre_llm_phase.py` (phase adapter)
**Recipe:** `pipeline/recipes/pre_llm.py`
**Steps:** `pipeline/steps/pre_llm/`

### Step 0.5: Context Needs Detection

**File:** `fusion/context_needs_detector.py`  
**Model:** `models/context_strategy.py`

Before any expensive loading, the `DeterministicContextNeedsDetector` analyzes the raw query to produce a `ContextPlan`. This plan controls what Step 1 loads, whether Step 1.5 runs the LLM refiner, and how Step 4 allocates token budgets.

- **Query type classification:** factual, analytical, comparative, generative, follow_up (regex-based, <1ms)
- **Cross-session detection:** phrase matching for "last time", "previous session", "compare with earlier"
- **Document scope detection:** `filters.document_id` present → `is_document_scoped: true`
- **KB candidate detection:** "template", "checklist", "same format" → triggers auto-apply ambient KB loading
- **LLM refinement gate:** `should_refine_with_llm = true` when `query_type in ("follow_up", "comparative")` OR `query_type == "generative" AND candidate_kb_needed`. Gates the optional ContextPlanRefiner (Step 1.5) to only run on ambiguous queries. Factual/analytical queries skip the LLM call entirely.
- **Budget planning:** rules-based allocation per query type (e.g., factual → 70% evidence, generative → 25% KB)
- **DESIGN TARGET:** Add a referential follow-up / focus-continuation class for queries like "this case", "that document", and "the order of events here" when prior turns or tool traces establish a focal document.
- **DESIGN TARGET:** Treat document scope as a derived working-memory signal, not just a frontend filter. High-confidence focal state and explicit filename mentions should also be able to mark a request as document-scoped.
- **DESIGN TARGET:** Let high-confidence referential follow-ups enter the refiner path even if they also look analytical.

Output: `ContextPlan` attached to `MCPContext.context_strategy` as `ContextStrategyTrace`, which flows through the entire pipeline and is returned in the API response as a flight recorder.

### Step 1: Load Context (Parallel, Conditional)

Two or three async tasks run concurrently, but cross-session loading is now conditional:

1. **Session Memory** (`memory/context_loader.py`) — ALWAYS
   - Loads conversation history from Redis
   - Creates LangChain `ConversationSummaryBufferMemory`
   - If Redis key missing, attempts restore from MongoDB longterm_summaries
   - Restores recent raw messages (not just summary) for better recall
   - Fallback: creates empty memory (no crash)

2. **Cross-Session Summaries** (`memory/parallel_context_loader.py`) — CONDITIONAL
   - Only runs when `ContextPlan.needs_cross_session = true` (explicit cross-session reference detected)
   - When skipped (95% of queries): 0ms, 0 tokens. `asyncio.gather` completes in ~1-5ms.
   - When it runs: MongoDB aggregation with `$match` (excludes current session), `$project` (summary fields only), `$sort`, `$limit(3)`.
   - Returns max 3 cross-session summaries.

3. **Knowledge Base Entries** (`memory/kb_context_loader.py`) — CONDITIONAL
   - Only runs when user selects KB entries in Ask AI (`metadata.kb_entry_ids`)
   - If no KB entries selected → this task is skipped, BAU flow
   - Calls Business Service `POST /v1/business/{id}/knowledge-base/resolve`
   - Business Service resolves entries by ID, returns content within token budget
   - 2s timeout, 3 retries with exponential backoff
   - Graceful degradation: returns empty list on failure

All use `asyncio.gather(return_exceptions=True)` for graceful degradation.

```
ParallelContextLoader.load_all(request=request)
  │
  ├─ Task 1: Business summaries (MongoDB)          ← always runs
  │
  └─ Task 2: KB entries (Business Service HTTP)     ← only if metadata.kb_entry_ids present
       │
       ├─ Guard: if not kb_entry_ids → skip entirely (zero overhead)
       └─ Loads ALL selected entries (ambient + selective) in one HTTP call
          Ambient (policies, style_guides, terminology) → Pass 1 prompt
          Selective (templates, exemplars, checklists) → held for Pass 2
```

### Step 1.25: DESIGN TARGET — Active Focus / Working Memory

The next architecture leap is a first-class `active_focus` object that tells CE what the current conversation is actually about.

- **Purpose:** resolve discourse references before retrieval, not after failure
- **Priority order:** explicit `document_id` filter → explicit filename/title mention → recent tool citations/document IDs → recent messages/rolling summary → cross-session memory only when explicitly loaded
- **Suggested fields:**
  - `focus_type`: `document | document_set | entity | workflow`
  - `document_id`
  - `document_filename`
  - `display_name`
  - `entity_markers`
  - `source`
  - `confidence`
  - `last_confirmed_turn`
- **Rule:** this step resolves focus from already-loaded context. It is working memory, not another retrieval pass.
- **Main downstream use:** Step 1.5 refiner turns vague follow-ups into self-contained `effective_query` strings, and Step 3 tool execution gets one shared focus contract instead of inferring focus independently in multiple places.

### Step 2: Assemble MCP Context

**File:** `fusion/mcp_context_assembler.py`

Combines request + memory + resources + KB entries + execution policy into a single `MCPContext` object that flows through the rest of the pipeline.

- Extracts human messages from chat history
- Maps raw KB entry dicts → `ResolvedKBContext` typed contract (`fusion/kb_resolution_mapper.py`)
- `ResolvedKBContext` has typed buckets: policies, style_guides, terminologies, templates, checklists, exemplars
- Attaches as `MCPContext.kb_context`
- Parses `ExecutionPolicy` from `request.metadata.execution_policy` (safe — returns defaults on any error)
- Attaches as `MCPContext.policy`
- **DESIGN TARGET:** Attach `MCPContext.memory["active_focus"]` so retrieval, prompting, recovery, and telemetry all operate from the same working-memory state.

```
MCPContext
  ├─ request (original query + metadata)
  ├─ session_id, conversation_id
  ├─ history (HumanMessages from chat memory)
  ├─ summary_memory (rolling summary string)
  ├─ resources (currently empty, future-ready)
  ├─ memory
  │    └─ active_focus                    ← DESIGN TARGET working-memory contract
  ├─ policy: ExecutionPolicy                 ← governs tool selection, cache, output
  │    ├─ allowed_tools / blocked_tools       (tool whitelist/blacklist)
  │    ├─ max_tool_calls: 3                   (cap on tool invocations)
  │    ├─ must_cite: false                    (citation requirement)
  │    ├─ max_response_tokens: null           (LLM max_tokens override)
  │    ├─ skip_cache / cache_write            (cache governance)
  │    └─ llm_tier: null                      (model tier seed for future routing)
  └─ kb_context: ResolvedKBContext           ← KB entries mapped to typed buckets
       ├─ policies: [...]                    (ambient — always in prompt)
       ├─ style_guides: [...]                (ambient — always in prompt)
       ├─ terminologies: [...]               (ambient — always in prompt)
       ├─ templates: [...]                   (user-selected — Pass 2 refinement)
       ├─ checklists: [...]                  (user-selected — Pass 2 refinement)
       ├─ exemplars: [...]                   (user-selected — Pass 2 refinement)
       ├─ trace: [KBAppliedTrace, ...]       (provenance — which entries applied)
       └─ total_token_cost: int              (for budget accounting)
```

### Step 3: Execute Tools

**File:** `client/mcp/client.py` (MCPClient)

```
MCPClient._run_tools_async():
  1. Connect to MCP Server via Streamable HTTP (`/mcp`)
  2. Load available tools (filtered by domain/tier)
  3. POLICY: Filter tools by allowed_tools/blocked_tools from ExecutionPolicy
  4. Select tools:
     ├─ If active_tools provided → use those (skip LLM selection)
     └─ Else → LLM selects from available tools
  5. Dedup identical tool calls
  6. POLICY: Cap tool_calls to max_tool_calls (default: 3)
  7. Inject request filters (e.g., document_id) into tool args
  8. Execute selected tools → get ToolMessages
  9. If all results empty → fallback to document_search (+ emit TOOL_FALLBACK_USED warning)
  10. Post-process results:
      a. ToolResultProcessor: filter low-relevance chunks
      b. EnvelopeNormalizer: wrap every result into ToolResultEnvelope
  11. Return ToolStageResult (with execution_warnings)
```

**Execution Policy Enforcement** (Step 3 + 6):
- `policy.allowed_tools`: whitelist — only these tools are available to the LLM
- `policy.blocked_tools`: blacklist — these tools are removed (takes precedence over whitelist)
- `policy.max_tool_calls`: after LLM selection + dedup, cap to this many calls (default 3, max 10)
- When no policy is provided, all tools are available and the default cap of 3 applies

**Tool Selection** (`client/mcp/tool_selector.py`):
- Data-driven, vertical-agnostic — no hardcoded tool names in the prompt
- LLM selects tools based on tool descriptions (selection_hint, usage_examples from MCP server)
- Conversation history and summary included for follow-up detection
- 30-second timeout
- Returns AIMessage with tool_calls
- **DESIGN TARGET:** When `active_focus` is singular and high-confidence, tool selection and query refinement should produce a self-contained query anchored to that document instead of relying on the runtime to recover meaning from "this case".

**Tool Execution** (`client/mcp/tool_executor.py`):
- Parallel execution via `asyncio.gather` — all tools run concurrently
- Each tool isolated: timeout or failure in one doesn't affect others
- 30-second timeout per tool
- Caches results in Redis (5-min TTL)
- Returns error ToolMessage on failure (never silently skips)

**Typed Tool Result Envelope** (`client/mcp/postprocessors.py` — `EnvelopeNormalizer`):

Every tool result is normalized into a structured envelope BEFORE prompt assembly:

```json
{
  "tool_name": "document_search",
  "status": "success",           // success | error | timeout | empty
  "summary": "Found 5 relevant document chunks.",
  "data": { ... full payload ... },
  "citations": ["contract.pdf", "amendment.pdf"],
  "chunk_count": 5,
  "truncated": false
}
```

Why this matters:
- SmartContextManager truncates by field priority: drops `data` first, keeps `summary` + `citations` always
- No more broken mid-JSON truncation — the LLM always sees what was found and where
- Error/timeout results are clearly typed, not ambiguous plain text
- `exclude_none=True` keeps the LLM-facing JSON clean (no `"confidence": null` noise)

**DESIGN TARGET: Focus-aware retrieval hardening**

- Auto-materialized providers should inherit `active_focus.document_id` when the query has singular focus but no explicit filter.
- `document_search` should distinguish broad portfolio search from singular referential follow-up instead of unconditionally skipping inherited scope.
- Singular-focus requests need a retrieval trust gate: if top evidence comes from unrelated documents, runtime should retry narrowed search or surface low-confidence retrieval instead of proceeding silently.
- Search telemetry should log vector/text/lexical zero-hit paths, top scores, threshold rejects, and whether focus scope was applied.
- Semantic tool-cache scope for retrieval should include a focus fingerprint, not just `document_id` or `all`.

### Step 4: Build Prompt

**File:** `fusion/prompt_builder.py` → `fusion/message_builder.py`

1. **SmartContextManager** optimizes context to fit 48,000 token budget:
   - KB token budget: capped at 40% of total (prevents templates from starving history)
   - Priority: KB entries (pre-reserved) > recent messages > tool results > summaries > resources
   - Adaptive history window: follow-up queries get 16 messages, standalone gets 6
   - Envelope-aware truncation: when tool results must be cut, drops `data` first, keeps `summary` + `citations`
   - Emits optimization warnings (TOOL_RESULT_TRUNCATED, HISTORY_TRUNCATED, SUMMARY_TRUNCATED, CONTEXT_BUDGET_EXCEEDED)
   - Logs what was dropped and budget utilization

2. **System Prefix** built from YAML templates (8 layers):

   ```
   Layer 1:   Identity — who the AI is
   Layer 2:   Persona — domain-specific expert persona
   Layer 3:   Domain Expertise — vertical-specific instructions
   Layer 4:   Business Context — user's business details
   Layer 4.5: KNOWLEDGE BASE CONTEXT ← KB entries injected here
              ├─ Policies & Instructions
              ├─ Tone & Style Requirements
              ├─ Glossary & Terminology
              ├─ Templates & Formats (FOLLOW THIS STRUCTURE)
              ├─ Checklists & Criteria
              └─ Reference Examples (MATCH THIS QUALITY)
   Layer 4.6: CITATION REQUIREMENT ← injected when policy.must_cite=true
              "You MUST cite the specific source document(s) for every factual claim."
   Layer 5:   Behavioral Rules — citation, formatting, guardrails
   Layer 6:   Response Mode — output format instructions
   Layer 7:   Tool Result Frame — how to interpret tool outputs
   ```

   **KB injection flow:**
   ```
   MessageBuilder.build_system_prefix(mcp_context)
     → reads mcp_context.kb_context (ResolvedKBContext)
     → passes to PromptComposer.compose(kb_entries_block=kb_context)
       → PromptComposer checks isinstance(kb_entries_block, ResolvedKBContext)
         → calls build_ambient_prompt_block(resolved_kb)
           → renders ALL user-selected entries with section headers
         → wraps in knowledge_base_frame YAML template
         → inserts as Layer 4.5 in the system prompt
   ```

   - Document-scoped context (if chatting about specific document)

3. **Message Assembly** (OpenAI message contract):
   ```
   [SystemMessage(s)]     — system prefix + summary + tool frame
   [chat history]         — previous conversation turns
   [HumanMessage]         — current user query
   [AIMessage]            — tool selection (with tool_calls)
   [ToolMessage(s)]       — tool execution results
   ```
   
   When `active_tools` is used (no LLM selection), an AIMessage is synthesized to maintain the contract.

---

## Phase 2: LLM

**File:** `phases/llm/default_llm_phase.py`

- Invokes LLM via LangChain `BaseLanguageModel.invoke()`
- Currently using OpenAI (gpt-4.1 locally, Bedrock Claude in production)
- 120-second timeout (config-driven)
- 48,000 token context budget
- Respects `policy.max_response_tokens` — if set, overrides the model's default max_tokens for this invocation only (uses `llm.bind(max_tokens=...)` for per-request override without mutating the singleton)
- Extracts token usage for telemetry
- Returns `LLMResult` with response text

---

## Phase 3: POST-LLM

**File:** `phases/post_llm/default_post_llm_phase.py`

Fire-and-forget background task (user gets response immediately):

1. **Save conversation turn to Redis** — adds user query + AI response to chat history
2. **Enrich AI message with metadata** — attaches tools_used, documents_referenced to the message
3. **Update rolling summary** — professional-grade LLM compression with 1,600 token cap
4. **Persist to MongoDB** — every 5 turns, writes session summary + recent raw messages
5. **Track KB usage** — if KB entries were applied, increments usage_count via Business Service
6. **DESIGN TARGET:** Keep episodic summary contracts aligned so long-term memory can safely feed future `active_focus` resolution. Session-summary storage and user-intent-summary storage must describe the same state model.

```
PostLLMPhase.execute()
  └─ asyncio.create_task(_persist_turn_background())
       ├─ PersistenceCoordinator.persist_turn_async()
       │   ├─ Save user/AI exchange to Redis
       │   ├─ Enrich last AI message with turn metadata
       │   ├─ Check compression triggers (token budget or turn count)
       │   ├─ If triggered: professional summary with entity preservation
       │   └─ Every 3 turns: write summary + 16 recent messages to MongoDB
       │
       └─ KBContextLoader.track_kb_usage(entry_ids)     ← if KB entries were used
            └─ POST /v1/business/{id}/knowledge-base/track-usage
```

Timeout: 30 seconds. Errors logged but never propagated to user.

---

## Memory System

### Three Layers

| Layer | Storage | TTL | Purpose |
|-------|---------|-----|---------|
| Immediate (current session) | Redis | 72h | Full conversation history (max 50 messages) |
| Rolling Summary | Redis (meta key) | 72h | Professional-grade LLM-compressed summary (capped at 2,400 tokens) |
| Long-term | MongoDB | Permanent | Session summaries + 16 recent raw messages, persisted every 3 turns |

### Compression Strategy

**File:** `memory/compression_strategy.py`

- Custom professional summary prompt (preserves document names, findings, dates, decisions)
- Compression triggers: token budget > 85% of 4,800 OR turn count ≥ 12
- Keeps last 12 raw messages after rollup (6 full turns)
- Hard cap: 2,400 tokens max for rolling summary (LLM re-compresses if exceeded)
- Fallback: tiktoken truncation if LLM re-compression fails

### Session Restoration

If Redis key is missing (TTL expired, Redis restart):
1. Check MongoDB `longterm_summaries` for this session
2. If found, restore summary AND recent raw messages into new Redis session
3. If not found, start fresh (no crash)

---

## Caching

### Four-Layer Cache Architecture

**Implemented:** April 2026  
**Status:** Layer 0 (prefix) LIVE, Layer 1 (tool) LIVE with semantic matching, Layer 2 (dedup) LIVE, Tier 2 (session semantic) LIVE

The Context Engine uses a four-layer cache architecture. Each layer protects a different expensive operation at a different point in the pipeline. They are not redundant — they compose.

```
Request arrives at CE
  │
  ▼
Layer 2: Dedup Guard (CacheInterceptor, Phase 0)
  │  Exact match on normalized query + session scope. 3-min TTL.
  │  Catches page refreshes, double-submits. Hit rate: ~5%.
  │  HIT → return cached response instantly. STOP.
  │  MISS ↓
  │
Tier 2: Session Semantic Cache (SessionSemanticCache)
  │  Context-aware semantic matching within the session.
  │  Embeds query + last 2 user messages, compares against cached turns.
  │  Hard-entity guardrail prevents entity-swapping hallucinations.
  │  Confidence-weighted merge combines evidence from multiple turns.
  │  Citation scoring ranks chunks by proven LLM usage.
  │  HIT → skip Phase 1, build lightweight prompt, run LLM only.
  │  MISS ↓
  │
Phase 1: Full Pipeline
  │  ├─ Context loading, tool execution, prompt assembly
  │  │
  │  └─ Layer 1: Tool Result Cache (MCPToolCache, inside Phase 1c)
  │       Semantic matching for search tools (document_search).
  │       Exact hash for non-search tools.
  │       HIT → skip 3-8s tool execution for this tool call.
  │       MISS → execute tool, cache result with embedding.
  │
Phase 2: LLM Call
  │  Layer 0: Provider Prefix Cache (automatic)
  │  Stable SystemMessage (Layers 1-7) cached by OpenAI/Anthropic.
  │  Variable context (summary, tool frame) in separate SystemMessage.
  │  Saves 50-90% on first 800+ input tokens, every request.
  │
Phase 2.5 → Phase 3 → Response
```

### Layer 0: Provider Prefix Cache

**File:** `cache/core/embedding_service.py` (model), `fusion/message_builder.py` (message ordering)

Not application-level caching — the LLM provider does it automatically. `MessageBuilder.assemble_final()` emits two SystemMessages:
1. **Stable prefix** (~800+ tokens): system prompt Layers 1-7. Identical across all turns for the same domain.
2. **Variable context**: conversation summary + tool result frame. Changes every turn.

OpenAI caches the stable prefix at 50% discount. Anthropic at 90% discount. Zero application code needed.

### Layer 1: Tool Result Cache

**File:** `cache/tool/mcp_tool_cache.py`

Two matching strategies:
- **Search tools** (`document_search`): Semantic similarity via `SimilarityEvaluator`. Stores query embeddings alongside results in Redis hashes scoped by document context. New queries compared against cached embeddings. Hit = cosine similarity ≥ 0.85 (configurable).
- **Non-search tools**: Exact args hash. Deterministic, zero false positives.

Storage architecture (metadata/payload split):
- **Metadata hash** (small): `tool_cache:sem_meta:{business_id}:{tool_name}:scope_{doc_id}` — query_text, query_embedding, payload_key, created_at
- **Payload keys** (large): `tool_cache:sem_data:{entry_id}` — full tool results stored separately

HGETALL on metadata fetches only embeddings (~1.5KB each), NOT multi-megabyte payloads. Payload fetched only on confirmed hit.

Eviction: Lua script for atomic bounded growth (max 10 entries per scope).
Fallback: In-memory OrderedDict when Redis is unavailable.
Invalidation: Business Service webhook clears all entries for a business.

### Layer 2: Dedup Guard

**File:** `cache/interceptor.py`, `cache/response/exact_cache.py`

Session-scoped exact match. Catches page refreshes and double-submits only.

- **Scope:** `business_id + session_id` (2 dimensions)
- **Key:** `cache:dedup:{scope}:{SHA256(normalized_query)}`
- **TTL:** 180 seconds (3 minutes)
- **Hit rate:** ~5% of organic traffic
- On hit: returns cached response instantly, full pipeline skipped
- On miss: falls through to Tier 2 session cache, then full pipeline

### Tier 2: Session Semantic Cache

**File:** `cache/session/session_semantic_cache.py`, `cache/session/eligibility.py`  
**Status:** LIVE

The intelligence layer. Caches Q&A context per session and uses semantic similarity to skip tool execution on follow-up queries about the same topic.

**How it works:**

```
New query arrives (after Layer 2 dedup miss)
  │
  ├─ Eligibility check (eligibility.py):
  │   ├─ First query in session? → skip (nothing to match)
  │   ├─ Mutation command ("Delete...", "Remove...")? → skip
  │   ├─ Freshness required ("latest", "today")? → skip
  │   └─ Policy skip_cache? → skip
  │
  ├─ Inject recent messages:
  │   └─ CacheInterceptor reads last 2 user messages from Redis session memory
  │      and attaches to request.metadata["recent_user_messages"]
  │
  ├─ Build context string: query + last 2 user messages
  │   → "What about clause 4.2? | discussed liability caps | reviewed MSA"
  │
  ├─ Embed context string (5ms, asyncio.to_thread, local model)
  │
  ├─ Compare against all cached turns in this session (HGETALL metadata)
  │   → find_all_matches(embedding, cached_embeddings, threshold=0.80)
  │
  ├─ Hard-Entity Guardrail (per match):
  │   Extract numbers, acronyms, IDs from both queries.
  │   If new query introduces entities NOT in cached query → REJECT.
  │   "liability cap in NDA" vs cached "liability cap in MSA" → REJECT (NDA ∉ {MSA})
  │   "Tell me more about that" vs cached "clause 4.2 analysis" → ACCEPT (no new entities)
  │
  ├─ Confidence-Weighted Merge:
  │   All surviving matches contribute their cached tool results.
  │   Chunks deduplicated by chunk_id. Citation scores aggregated.
  │   Sorted by citation_score descending (most-cited chunks first).
  │
  └─ HIT: Merged payload → CacheInterceptor attaches to request.metadata
     → ContextEnginePipelineOrchestrator skips Phase 1, builds lightweight prompt:
       [SystemMessage: "Use this cached context to answer..."]
       [SystemMessage: cached tool results (top 20 chunks)]
       [SystemMessage: previous response on this topic]
       [HumanMessage: new query]
     → LLM generates fresh response (not cached response verbatim)
     → Lightweight memory append: user query + AI response → Redis
       (no full persistence — compression/summary catches up next pipeline run)
```

**Citation Scoring** (in `cache/response/citation_scorer.py`):

After the LLM responds on a full pipeline run, before caching the turn, each tool result chunk is scored by word overlap with the response. Chunks the LLM actually cited get `citation_score=1`. Over multiple turns, chunks cited repeatedly accumulate higher scores. When the confidence-weighted merge combines evidence from multiple turns, it sorts by citation_score — the most-proven chunks appear first in the LLM's context.

**Storage:**
- Metadata hash: `cache:session:{business_id}:{session_id}:meta` — context_embedding, query_text, payload_key, created_at
- Payload keys: `cache:session:payload:{entry_id}` — response, response_mode, tool_results (with citation scores)
- Max 20 entries per session. Lua script for atomic eviction.
- TTL: 1 hour.

**What Tier 2 skips vs keeps on a hit:**

| Pipeline Phase | On Tier 2 HIT |
|---|---|
| Phase 1a: Context loading | SKIPPED |
| Phase 1 (5C): Plan refinement | SKIPPED |
| Phase 1b: MCP context assembly | SKIPPED |
| Phase 1c: Tool execution | SKIPPED |
| Phase 1d: Prompt assembly | REPLACED (lightweight prompt) |
| Phase 2: LLM call | RUNS (lighter, ~$0.005 vs $0.03) |
| Phase 2.5: KB refinement | SKIPPED (no KB context loaded) |
| Phase 3: Post-LLM persistence | REPLACED (lightweight Redis append only) |

### Shared Primitives (`cache/core/`)

**SimilarityEvaluator** (`cache/core/similarity_evaluator.py`):
- Reusable semantic matching primitive used by both Layer 1 and Tier 2
- Protocol: `SimilarityEvaluatorProtocol` in `core/interfaces.py`
- Methods: `embed()`, `similarity()`, `is_match()`, `find_best_match()`, `find_all_matches()`
- Returns `SimilarityMatch(matched, score, index)` dataclass
- Stateless, thread-safe, DI singleton
- Uses `LocalEmbeddingService` (all-MiniLM-L6-v2, 384 dims, ~5ms per embed)

**CacheScope** (`cache/core/cache_scope.py`):
- 2-dimension scope: `business_id + session_id`
- Used by Layer 2 dedup and Tier 2 session cache

### Cache File Structure

```
cache/
├── __init__.py              # Re-exports for backward compat
├── core/                    # Shared primitives (reusable across all layers)
│   ├── cache_scope.py       # Scope key builder (business + session)
│   ├── embedding_service.py # Local embedding model (all-MiniLM-L6-v2)
│   └── similarity_evaluator.py  # Semantic matching primitive
├── dedup/                   # Layer 2: Dedup guard
│   ├── interceptor.py       # Wraps orchestrator, owns response-cache facade
│   ├── cache_stats.py       # Distributed Redis counters
│   ├── exact_match_cache.py # Tier 1 exact match (3-min TTL)
│   ├── semantic_cache_v2.py # Old Tier 2 (DEPRECATED, replaced by session/)
│   └── tiered_cache.py      # Tier 1 + Tier 2 orchestrator
├── session/                 # Tier 2: Session semantic cache
│   ├── eligibility.py       # Cacheable query classifier + hard-entity guardrail
│   └── session_semantic_cache.py  # Context-aware semantic matching per session
└── tool/                    # Layer 1: Tool result cache
    └── mcp_tool_cache.py    # Semantic + exact tool result cache
```

### Configuration

```yaml
caching:
  semantic_cache:
    enabled: true              # Master switch (Layer 2 dedup)
    ttl_seconds: 180           # 3 minutes (dedup only)
    max_entries_per_scope: 50
    embedding_model: "all-MiniLM-L6-v2"

  session_cache:
    enabled: true              # Tier 2 session semantic cache
    similarity_threshold: 0.80 # Context-aware matching threshold
    max_entries_per_scope: 20  # Max cached turns per session
    ttl_seconds: 3600          # 1 hour
    context_window: 2          # Last N user messages for context embedding

  tool_cache:
    enabled: true              # Layer 1 tool result cache
    default_ttl: 300           # 5 minutes
    similarity_threshold: 0.85 # For semantic-matched search tools
    max_entries_per_scope: 10  # Max cached queries per document scope
    search_tools:
      - document_search
```

### Failure Modes

| Failure | Impact | Mitigation |
|---------|--------|------------|
| Redis down | All cache layers miss | Fail-open — full pipeline runs. Layer 1 has in-memory fallback. |
| Embedding model fails to load | Semantic matching disabled | Layer 1 falls back to exact hash. Tier 2 returns None. |
| Lua script evicted (ElastiCache) | NOSCRIPT error on write | Auto-reload script and retry (both Layer 1 and Tier 2). |
| Similarity threshold too low | False positive cache hits | Configurable per layer. Hard-entity guardrail catches entity swaps. |
| Session cache serves wrong context | Hallucination risk | Hard-entity guardrail rejects entity-swapped matches. Context-aware embedding reduces false positives. |

---

## Knowledge Base Integration

**Status:** LIVE — User-selected KB entries + detector-triggered auto-apply ambient entries

### How It Works

KB entries reach the pipeline through two paths:

**Path 1: User-selected (explicit)** — User picks entries via the 📚 picker in Ask AI. All entry types allowed (templates, checklists, exemplars, policies, etc.). Full token budget (2000).

**Path 2: Detector-triggered auto-apply (implicit)** — When the `ContextNeedsDetector` detects KB-relevant phrases ("template", "same format", "style guide") but the user didn't select entries, the system auto-loads only safe ambient entries (policies, style guides, terminology) that the user configured as `auto_apply=true`. Reduced token budget (900), max 3 entries. NO templates, checklists, or exemplars — those require explicit UI selection.

```
Ask AI (Frontend)
  │
  ├─ Path 1: User selects KB entries via 📚 picker
  │   └─ metadata.kb_entry_ids: ["kb_abc", "kb_def"]
  │
  └─ Path 2: User types "draft this in the same format"
      └─ No kb_entry_ids, but ContextNeedsDetector sets candidate_kb_needed=true

Context Engine (Phase 1: Pre-LLM)
  │
  ├─ ParallelContextLoader checks both paths:
  │
  │   Path 1 (user-selected, takes priority):
  │   └─ kb_entry_ids present? → load_kb_entries(entry_ids=[...], token_budget=2000)
  │       └─ All entry types allowed. Full budget.
  │
  │   Path 2 (detector-triggered, conservative):
  │   └─ No kb_entry_ids BUT candidate_kb_needed=true?
  │       → load_auto_apply_ambient_entries(auto_apply_only=true,
  │           entry_types=["policy","style_guide","terminology"],
  │           token_budget=900, max_entries=3)
  │       └─ Only ambient entries. Reduced budget. No templates/checklists.
  │       └─ CE-side _filter_resolved_entries() double-checks constraints
  │           (defense in depth for rolling deploys)
  │
  │   Neither path? → Skip KB entirely (zero overhead, BAU flow)
  │
  ├─ MCPContextAssembler maps entries → ResolvedKBContext
  │   └─ Routes by type: policies, style_guides, terminologies, templates, etc.
  │
  ├─ SmartContextManager reserves KB token budget (from ContextPlan.kb_budget_pct)
  │
  └─ PromptComposer injects as Layer 4.5 (ambient entries only in Pass 1)
```

### Guard: Safety Mechanisms

1. **No selection + no detector signal = no injection.** Zero HTTP calls, zero tokens.
2. **Detector-triggered path is intentionally narrow:** only `policy`, `style_guide`, `terminology` types with `auto_apply=true`. Templates and checklists require explicit user selection.
3. **Defense in depth:** CE-side `_filter_resolved_entries()` re-enforces `auto_apply` and `entry_type` constraints even if Business Service ignores the params (rolling deploy safety).
4. **Token budget separation:** User-selected gets 2000 tokens. Auto-apply gets 900 tokens. Can't accidentally consume the full budget.

### Two-Pass Architecture (KB Refinement)

**File:** `phases/kb_refinement/default_kb_refinement_phase.py`

When users select KB templates/exemplars, the system uses a two-pass approach:

```
Pass 1 (Main LLM Phase):
  → System prompt has ONLY ambient KB (policies, style guides, terminology)
  → Templates/exemplars are NOT in the prompt — they'd distract from analysis
  → LLM focuses entirely on understanding the document and extracting facts
  → Result: Rich content with all facts, names, dates, amounts

Pass 2 (KB Refinement Phase — conditional):
  → Takes Pass 1 output as input
  → Injects KB templates as the ONLY formatting instruction
  → LLM reformats Pass 1 content into the template structure
  → Result: Document that follows the exact template with real data
```

**Why two passes:**
- Pass 1 focuses on WHAT (understanding the document)
- Pass 2 focuses on HOW (formatting to match the template)
- Single-pass tries to do both simultaneously → generic output
- Two-pass produces dramatically better template adherence

**Conditions for Pass 2 to run:**
1. KB entries were selected by the user
2. KB entries include templates, exemplars, or checklists
3. Pass 1 response is substantial (≥ 100 chars, not an error)

**Failure mode:** If Pass 2 fails (timeout, LLM error), the original Pass 1 response is returned. The user gets a good answer without template formatting rather than no answer.

### Level 2: Style Extraction (Live)

**File:** `phases/kb_refinement/style_extractor.py`

Users paste a document they're proud of, and the system extracts reusable style rules. The full pipeline is wired end-to-end:

```
User pastes document text in KB management UI
  → Frontend calls BS POST /v1/businesses/me/knowledge-base/extract-style
  → BS proxies to CE POST /v1/context-engine/extract-style
  → StyleExtractor.extract(document_text)
    → LLM analyzes: structure, tone, terminology, formatting, density
    → Returns: auto-generated KB entries (style_guide, terminology)
  → User reviews and saves as KB entries
  → Future queries with these entries active follow the extracted style
```

This is vertical-agnostic — works for any document type (briefs, audit reports, proposals).
Automatic extraction on document upload is a future enhancement (BL-053).

### Files

| File | Role |
|------|------|
| `memory/kb_context_loader.py` | HTTP client to Business Service /resolve endpoint |
| `memory/parallel_context_loader.py` | Runs KB loading as parallel task (conditional) |
| `fusion/kb_resolution_mapper.py` | Maps raw dicts → `ResolvedKBContext` typed contract |
| `fusion/mcp_context_assembler.py` | Attaches `kb_context` to `MCPContext` |
| `fusion/prompt_composer.py` | Renders KB entries as Layer 4.5 in system prompt |
| `fusion/message_builder.py` | Passes `kb_context` to composer |
| `phases/post_llm/default_post_llm_phase.py` | Tracks KB usage (fire-and-forget) |

### Configuration

```yaml
kb:
  enabled: true
  business_service_url: "http://localhost:8005"
  resolve_timeout: 2.0
  default_token_budget: 2000
  max_entries_per_request: 8
  # Detector-triggered auto-apply (conservative ambient entries only)
  auto_apply_token_budget: 900
  auto_apply_max_entries: 3
```

### Failure Modes

| Failure | Impact | Mitigation |
|---------|--------|------------|
| Business Service /resolve times out | No KB in prompt | 2s timeout, 3 retries. AI works without KB. |
| Business Service down | No KB in prompt | Graceful degradation — empty list returned. |
| KB tokens exceed 40% budget | Capped | SmartContextManager hard-caps KB at 40% of context window. |
| Entry type mismatch (style_guide vs style_rule) | Entry classified as policy | Fallback in mapper — content still injected, just different section header. |

---

## Dependency Injection

**Files:** `di/container_manager.py`, `di/context_engine_container.py`, `di/core_infra_container.py`

All components are wired via DI containers:
- `CoreInfraContainer` — MongoDB, Redis, Bedrock clients
- `ContextEngineContainer` — phases, services, cache, memory
- `MCPClientContainer` — transport, tool loader, selector, executor

This enables:
- Swapping implementations (e.g., OpenAI → Bedrock)
- Testing with mocks
- Configuration-driven behavior

---

## Observability

- **Structured logging** via `shared_layer.logging.StructuredLogger`
- **Telemetry coordinator** tracks stage durations, token usage, error counts
- Every request gets a trace_id for end-to-end tracking
- **Execution warnings** surface silent degradations in every response

### Execution Warnings

**File:** `models/execution_warning.py`, `observability/telemetry_coordinator.py`

Every CE response includes an `execution_warnings` list — not just in debug mode. This surfaces silent degradations so callers (frontend, workflow engine, monitoring) know when something fell back.

```json
{
  "response": "...",
  "response_mode": "auto",
  "execution_warnings": [
    {
      "code": "TOOL_RESULT_TRUNCATED",
      "message": "2 tool result(s) truncated or dropped",
      "stage": "context_optimization",
      "severity": "warning"
    },
    {
      "code": "KB_REFINEMENT_TIMEOUT",
      "message": "KB refinement (Pass 2) timed out, returning Pass 1 response",
      "stage": "kb_refinement",
      "severity": "degraded"
    }
  ]
}
```

**Warning codes (14 total):**

| Code | Stage | Trigger |
|---|---|---|
| `CACHE_BYPASSED` | cache_intercept | Policy skip_cache or cache read error |
| `CACHE_WRITE_FAILED` | cache_intercept | Fire-and-forget write failed |
| `KB_LOAD_FAILED` | context_loading | Business Service returned error/timeout |
| `KB_REFINEMENT_FAILED` | kb_refinement | Pass 2 errored, returned Pass 1 |
| `KB_REFINEMENT_TIMEOUT` | kb_refinement | Pass 2 timed out, returned Pass 1 |
| `TOOL_RESULT_TRUNCATED` | context_optimization | SmartContextManager truncated tool results |
| `TOOL_EXECUTION_TIMEOUT` | tool_execution | Individual tool timed out |
| `TOOL_EXECUTION_FAILED` | tool_execution | Individual tool errored |
| `TOOL_FALLBACK_USED` | tool_execution | All tools empty, fell back to document_search |
| `SESSION_MEMORY_DEGRADED` | context_loading | Redis failed, using fallback memory |
| `QUERY_REWRITE_FAILED` | query_rewrite | Rewriter errored, using original query |
| `SUMMARY_TRUNCATED` | context_optimization | Rolling summary was truncated to fit budget |
| `HISTORY_TRUNCATED` | context_optimization | Chat history was truncated |
| `CONTEXT_BUDGET_EXCEEDED` | context_optimization | KB context exceeded 40% budget cap |

**Severity levels:**
- `info` — expected behavior (cache bypass by policy, history truncation on long sessions)
- `warning` — unexpected but handled (tool fallback, query rewrite failure)
- `degraded` — answer quality may be affected (session memory fallback, KB refinement failure)

**Architecture:** Warnings accumulate on the per-request `RequestTracker.warnings` list (not on any singleton). The `ContextEnginePipelineOrchestrator` serializes them into the response dict. The `CacheInterceptor` merges its own warnings (cache-level) with the orchestrator's warnings (pipeline-level).

---

## Execution Policy

**File:** `models/execution_policy.py`

A typed governance object parsed from `request.metadata.execution_policy`. Controls tool selection, caching, and output behavior per-request. When absent, defaults produce identical behavior to pre-policy CE (fully backward compatible).

```python
class ExecutionPolicy(BaseModel):
    allowed_tools: Optional[List[str]] = None      # Tool whitelist (None = all)
    blocked_tools: Optional[List[str]] = None      # Tool blacklist (precedence over whitelist)
    max_tool_calls: int = 3                         # Cap on tool invocations (1-10)
    require_tool: bool = True                       # Seed field (not yet enforced in selector prompt)
    must_cite: bool = True                          # Injects citation requirement into system prompt
    max_response_tokens: Optional[int] = None       # Override LLM max_tokens (100-16000)
    skip_cache: bool = False                        # Bypass tiered cache
    cache_write: bool = True                        # Allow cache writes (False = read-only)
    llm_tier: Optional["fast"|"standard"|"strong"] = None  # Seed for future model routing
```

**Parsing:** `ExecutionPolicy.from_metadata(request.metadata)` — never throws, returns defaults on any parse error.

**Enforcement points:**

| Field | Where Enforced | File |
|---|---|---|
| `allowed_tools` / `blocked_tools` | Before LLM tool selection | `client/mcp/client.py` |
| `max_tool_calls` | After LLM selection + dedup | `client/mcp/client.py` |
| `must_cite` | System prompt Layer 4.6 | `fusion/message_builder.py` |
| `max_response_tokens` | LLM invocation via `llm.bind()` | `phases/llm/default_llm_phase.py` |
| `skip_cache` | Cache interceptor bypass | `cache/interceptor.py` |
| `cache_write` | Cache write guard | `cache/interceptor_helpers.py` / `cache/response/write_back.py` |
| `llm_tier` | Stored on MCPContext (not routed yet) | `fusion/mcp_context_assembler.py` |
| `require_tool` | Seed field (not enforced yet) | — |

**Example request with policy:**
```json
{
  "query": "Analyze this contract",
  "business_id": "kumar_law_001",
  "metadata": {
    "execution_policy": {
      "allowed_tools": ["document_search", "document_analyzer"],
      "max_tool_calls": 2,
      "must_cite": true,
      "skip_cache": true
    }
  }
}
```

---

## Response Contract

Every CE response includes these fields:

```json
{
  "success": true,
  "data": {
    "response": "The contract contains...",
    "response_mode": "auto",
    "context_strategy": {
      "schema_version": "context_strategy.v1",
      "query_type": "factual",
      "layout_hint": "evidence_first",
      "needs_cross_session": false,
      "is_document_scoped": true,
      "candidate_kb_needed": false,
      "planned": {
        "evidence_budget_pct": 0.70,
        "history_budget_pct": 0.10,
        "kb_budget_pct": 0.10
      },
      "actual": {
        "cross_session_loaded": false,
        "kb_entries_loaded": 0,
        "evidence_tokens_used": 4200,
        "history_tokens_used": 800,
        "cache_hit": false,
        "cache_tier": null,
        "tools_skipped": false,
        "tool_calls_count": 2,
        "tool_result_count": 2
      },
      "reasons": ["document_scoped", "query_type:factual"]
    },
    "debug_logs": [],
    "execution_warnings": [
      {"code": "CACHE_BYPASSED", "message": "...", "stage": "cache_intercept", "severity": "info"}
    ],
    "cache_hit": false,
    "cache_tier": null,
    "cache_check_time": 0.012,
    "service_time": 3.45
  }
}
```

`context_strategy` is always present. It records what the planner intended (`planned`) and what the pipeline actually used (`actual`). Schema-versioned for forward compatibility. Safe for UI consumption — no raw prompts, chunks, or sensitive identifiers.

`execution_warnings` is always present (empty list if no warnings). Frontend can safely ignore it until ready to display.

---

## Configuration

**File:** `config/context_engine_config.yaml`

Key settings:
- LLM model and parameters
- Redis connection
- MongoDB connection
- Cache TTLs and thresholds
- Token budgets
- Feature flags

**File:** `config/prompt_templates.yaml`

All prompt text. Adding a new vertical = adding a YAML block. Zero code changes.

---

---

## End-to-End Query Flow (UI to Response)

For the complete code-validated pipeline trace with exact files, functions, config keys, and data flow at every step, see **`LIVE_QUERY_PIPELINE_TRACE.md`**.

Summary of the 14-step live path:

```
[Step 1]  UI: QueryInterfaceComponent.onSubmit() → QueryService.executeQuery()
[Step 2]  HTTP: POST /v1/query (JWT to Business Service proxy, retry on 503)
[Step 3]  CE Entrypoint: query.py → handler.py → container.cache_interceptor()
[Step 4]  Phase 0: CacheInterceptor — Layer 2 dedup + Tier 2 session semantic
[Step 5]  Phase 1: Context planning + conditional loading
          5A: Deterministic ContextNeedsDetector (query type, cross-session, KB signals)
          5B: Parallel load — session memory (Redis), cross-session (MongoDB, conditional), KB (BS HTTP, conditional)
          5C: Optional ContextPlanRefiner (fast LLM, gated to follow_up/comparative/generative+KB)
[Step 6]  ELIMINATED — merged into Step 5C
[Step 7]  Phase 1b: MCPContext assembly — KB mapping, ExecutionPolicy parsing, memory injection
[Step 8]  Phase 1c: MCP tool discovery (`/mcp`) → selection (LLM or active_tools) → auto-materialization → artifact DAG execution → recovery
[Step 9]  Phase 1d: Prompt assembly — SmartContextManager (plan-driven budgets) → MessageBuilder (prefix-cached)
[Step 10] Phase 2: LLM invocation (gpt-5, 120s timeout, policy.max_response_tokens override)
[Step 11] Phase 2.5: KB refinement (conditional — only when templates/exemplars selected)
[Step 12] Phase 3: Fire-and-forget persistence (Redis + MongoDB every 3 turns + KB usage tracking)
[Step 13] Response: ContextEnginePipelineOrchestrator bundle + ContextStrategyTrace → CacheInterceptor → MCPResponse
[Step 14] UI: QueryService parses response, displays text + tools_used badges
```

### Known Gaps (from code validation)

- **UI does not send `domain` or `tier`** — CE defaults to `all`/`free`, meaning all users see all tools regardless of subscription.
- **UI does not send `execution_policy`** — all policy fields use defaults. No frontend control surface exists.
- **CE does not validate browser JWT directly** — Business Service is the authenticated proxy boundary. It validates JWT, injects `business_id`/`user_id`, and calls CE with a server-side key.
- **UI ignores `execution_warnings`** — warnings like TOOL_FALLBACK_USED, KB_REFINEMENT_TIMEOUT are returned but never displayed.
- **Browser CE key exposure is closed** — Angular no longer carries service credentials; AI query and session-summary calls go through Business Service.
- **`ExecutionPolicy.require_tool` and `llm_tier`** — seed fields, not enforced by any code path.
- **`MCPContext.resources`** — always empty list. Slot exists but nothing populates it.

---

*For the full platform architecture, see `../platform/OMINSIGHTS_PLATFORM_ARCHITECTURE.md`.*
*For the code-validated pipeline trace, see `LIVE_QUERY_PIPELINE_TRACE.md`.*
