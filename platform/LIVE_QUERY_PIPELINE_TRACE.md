# OmInsights — Live Query Pipeline Trace (Code-Validated)

> **Version:** 3.7.0
> **Last Updated:** May 19, 2026
> **Method:** Current-state claims are validated against live source code. Proposed upgrades are marked **DESIGN TARGET** and are not yet implemented unless stated otherwise.
> **Scope:** End-to-end trace from UI query submit through Context Engine, MCP Server, LLM, and back to UI
> **Changes in v2.0:** Domain/tier propagation (Q1), session ID alignment (Q2), three-layer cache redesign (Q3/Q4)
> **Changes in v2.1:** Tier 2 session semantic cache with context-aware matching, hard-entity guardrail, confidence-weighted merge, citation scoring
> **Changes in v2.2:** ContextNeedsDetector + ContextPlanner (conditional loading, query classification, budget planning), ContextStrategyTrace flight recorder in every response, cross-session loading now opt-in, KB auto-apply ambient entries
> **Changes in v2.3:** Step 6 (standalone query rewrite) eliminated — merged into Step 5C as ContextPlanRefiner. LLM refinement gated to follow_up/comparative/generative+KB queries only. Strict rewrite safety checks (entity drift, length, confidence). Original query always preserved in context_strategy trace.
> **Changes in v2.4:** Browser CE key removed. UI query/session-summary calls go through Business Service proxy; CE remains server-to-server.
> **Changes in v2.5:** Step 8 now has metadata-driven typed artifacts: request-local artifact board, provider/consumer scheduling from `provides/requires`, admission control (`max_tokens`, `max_items`, `prefer`), trace recording, and sanitized MCP execution logs.
> **Changes in v2.6:** Step 8 auto-materializes missing provider tools before execution. The rule is metadata-only: if a selected tool requires an artifact and no selected tool provides it, CE may insert one eligible provider from the already filtered tool set. Eligibility requires safe `side_effect` metadata (`none`/`read`), auto-selectable/provider metadata, satisfiable provider dependencies, `ExecutionPolicy.max_tool_calls` headroom, max 1 insertion, effective query + request filters only, and full tracing in `context_strategy.actual.auto_inserted_tools`.
> **Changes in v2.7:** Step 11 KB refinement is now a constrained Pass 2. It skips structured/raw_json modes, selects KB artifacts with deterministic precedence and token caps, carries bounded evidence forward from Pass 1, requires structured JSON output from the refinement model, validates critical facts before accepting the rewrite, fails open to Pass 1 on degradation, and records combined Pass 1 + Pass 2 token usage. Step 10 token extraction is now dict-aware for providers that return `usage_metadata` as a mapping.
> **Changes in v2.7.1:** Step 11 KB refinement now validates named entities (organizations, proper names, document titles) alongside amounts/dates/references. Confidence scoring (0.0-1.0) determines acceptance threshold (≥0.85). KB refinement metrics exposed in `context_strategy.actual`: `kb_refinement_triggered`, `kb_refinement_accepted`, `kb_refinement_confidence`, `kb_refinement_template_coverage_pct`, `kb_refinement_missing_fields`, `kb_refinement_pass2_tokens`. Evidence extraction improved for nested tool result payloads.
> **Changes in v2.8.0:** Post-LLM persistence has a bounded in-process dispatch lane (`max_inflight_tasks`, dedicated executor, `essential` degrade mode), per-message metadata now survives Redis + LangChain round-trips, Mongo session checkpoint writes retry before downgrading to partial success, and `persistence_outcome` structured logs make async durability visible. CE, Business Service, and MCP direct runtime manifests were also refreshed to the current stable-compatible dependency sets verified in local runtime.
> **Changes in v2.8.1:** Step 13 now has a typed public response contract (`ce_response.v1`) and a separate internal response bundle. Cache metadata is nested under `data.cache`, `tools_used` and generic `sources` are first-class fields, synchronous `token_usage` is surfaced, exact cache hits return the full response shape, and the Business Service proxy now preserves structured CE error bodies and trace headers instead of collapsing them into generic `CE_ERROR` strings.
> **Changes in v2.8.2:** Step 14 now normalizes the CE/BS response envelope once in `QueryService`, preserves the richer assistant metadata shape through Ask AI sessions, renders multiple tool badges and source references in the main chat and query box, and fixes rerun semantics so `selected_tools` stay a user control while `tools_used` remain an observed outcome.
> **Changes in v2.8.3:** Semantic-cache-hit turns now dispatch the normal post-LLM bookkeeping lane, so `persistence_outcome`, Mongo session checkpoints, KB usage tracking, and eval hooks stay truthful on cache-heavy sessions. Document chat also preserves and re-renders the richer assistant metadata contract (`toolsUsed`, `sources`, `tokenUsage`, `contextStrategy`, `cache`, `requestId`, `traceId`) instead of flattening back to a plain transcript.
> **Changes in v2.9.0:** Step 11.5 Answer Grounding Guard implemented in observation mode. Deterministic runtime truth contract: derives GroundingMode from existing CE signals, runs synchronous grounding checks after KB refinement, writes guard result to `context_strategy.actual`, emits versioned eval events via PostTurnHookProtocol, and handles exact cache hits with stored/synthesized guard metadata. Observation mode never modifies responses. Includes golden eval suite (15 fixture cases) and EvalEventWriter as first real post-turn hook.
> **Changes in v2.9.1:** Step 11.5 release-gate hardening is now reflected in the trace. Full `GroundingGuardResult` and serialized tool evidence flow into eval events and cache metadata; exact cache hits reuse or synthesize guard metadata before emitting `cache_hit_served`; CE fails startup when `CE_API_KEY` is missing outside local/dev/test; CE and MCP reject local deterministic LLM providers outside local/dev/test unless explicitly test-overridden. This update also records the now-implemented active-focus working-memory path.
> **Changes in v3.0.0:** Current-state paths now match the post-refactor CE codebase. Runtime entry is recipe-driven, Pre-LLM is split into capability steps, and the large KB refinement, SmartContext, persistence, MCP adapter, and cache modules now live behind responsibility-named collaborators. This version also records the architecture decision that CE phases stay in-process; future extraction is by capability boundary, not by adding network hops between Pre-LLM, LLM, and Post-LLM.
> **Changes in v3.1.0:** Step 8 now includes CE-owned evidence planning before MCP provider execution. Required evidence is planned deterministically, optional evidence is LLM-planned only when scoped and strictly validated, provider calls dedupe across required/optional consumers, sufficiency is explicit (`min_items`, `requires_citations`, `on_insufficient`), passive filenames are labels only, and missing/malformed planner output does not trigger evidence guessing.
> **Changes in v3.2.0:** CE routes now resolve through `RecipeRequestProcessor` to exactly one named route recipe. `/v1/context-engine` uses `ConversationalQueryRecipe`; `/v1/context-engine/extract` uses `StructuredExtractionRecipe`; Pre-LLM is recipe-owned through named profiles; shared steps live in `pipeline/steps/` and do not import recipe packages.
> **Changes in v3.3.0:** CE recipe DI is now route-owned. `ContextEngineContainer` composes `ConversationalQueryContainer` and `StructuredExtractionContainer`; each recipe container declares its own profile, executor, recipe, and processor dependencies. Structured extraction remains lean and does not wire session memory, KB loading, prompt build, LLM synthesis, grounding, or PostLLM.
> **Changes in v3.4.0:** Recipe-level parent aliases are removed. Conversational query cache interception uses recipe-container processors directly, and structured extraction calls `structured_extraction.processor` directly.
> **Changes in v3.5.0:** `RunPreLLMProfileStep` now validates each route recipe's declared Pre-LLM output contract before downstream steps run. Conversational query requires full prompt-ready output; structured extraction requires only tool-ready output and intentionally permits empty `final_messages`.
> **Changes in v3.6.0:** Every response `context_strategy` now includes top-level `recipe_name`, including conversational query, semantic-cache continuation, exact-cache hit, and structured extraction paths. Runtime execution units live under `pipeline/executors/`; any "Phase" labels in this trace are stage labels, not package names.
> **Changes in v3.7.0:** Semantic response-cache hits now run the dedicated `conversational_semantic_cache_continuation` recipe selected by `CacheInterceptor`; client-supplied `session_cache_payload` is ignored.
> **Design Note:** This document also records the target-state upgrades needed to make CE and MCP robust on referential follow-up queries such as "this case", "that document", and "the order of events here". Those items are marked **DESIGN TARGET** and do not describe live behavior yet.

---

## Table of Contents

1. [Step-by-Step Pipeline Trace](#1-step-by-step-pipeline-trace)
2. [Current Runtime Flow Diagram](#2-current-runtime-flow-diagram)
3. [Config-Impact Section](#3-config-impact-section)
4. [Current Runtime State Matrix](#4-current-runtime-state-matrix)
5. [Appendix: Design Targets Still Not Current Runtime](#5-appendix-design-targets-still-not-current-runtime)
6. [Appendix: Step 8 Future Improvements](#6-appendix-step-8-future-improvements)

---

## 1. Step-by-Step Pipeline Trace

### Step 1: UI Query Submit

**Files:**
- `src/app/shared/components/data-display/query-interface/query-interface.component.ts`
- `src/app/core/services/query.service.ts`
- `src/app/core/models/tool.model.ts`

**What happens:**
User types a query in `QueryInterfaceComponent`, optionally selects tool chips, clicks submit. `onSubmit()` calls `QueryService.executeQuery(businessId, query, { tools })`.

**Data constructed** (`QueryService.executeQuery()`):
```typescript
const request: QueryRequest = {
  request_id: `req_${Date.now()}_${random}`,   // Generated client-side
  business_id: businessId,                       // From component input
  user_id: authService.currentUser()?.id,        // From JWT-decoded user
  session_id: options?.session_id || _currentSessionId(),  // Synced from SessionService
  query: query,
  domain: businessService.currentBusiness()?.domain || 'all',  // From cached business object
  tier: mapPlanToTier(businessService.currentBusiness()?.plan), // Mapped: free/starter/growth→free, pro→pro
  active_tools: options?.tools,                  // User-selected tool slugs (or undefined)
  document_filenames: options?.document_filenames,
  response_mode: normalizeResponseMode(options?.responseMode),  // Default: 'auto'
  data_type: options?.dataType,
  filters: options?.document_id ? { document_id: options.document_id } : undefined,
  metadata: options?.kb_entry_ids?.length ? { kb_entry_ids: options.kb_entry_ids } : undefined,
  debug: options?.debug || false
};
```

**Key observations:**
- `domain` is now sent from the cached `BusinessService.currentBusiness()` object. Falls back to `"all"` if business not loaded yet. The CE `Request.domain` field accepts any string (max 50 chars) — no Literal restriction, so new verticals need zero CE code changes.
- `tier` is mapped from `BusinessPlan` enum: `free/starter/growth → "free"`, `pro → "pro"`. Enterprise reserved for future.
- `session_id` is synced from `SessionService` via `queryService.setSessionId()` at all 6 transition points in `OwnerChatComponent` (load, create-success, create-fallback, select, delete, onSubmit-fallback). The ID format is debuggable: `sess_{bizShort}_{userShort}_{timestamp}_{random}` (e.g., `sess_kumar_usr42_1713400000_a3f8k`). However, when sessions are created by the backend `SessionService.createSession()`, the ID comes from the BS (`session_{timestamp}_{uuid8}`), and that ID is synced to QueryService.
- `_currentSessionId` initializes as empty string `''` (not a generated ID). It's always set by `loadSessions()` or `createNewSession()` before any query fires. If somehow empty at query time, `executeQuery()` falls back to `generateSessionId()`.
- `execution_policy` is still NOT sent by the UI. ExecutionPolicy always uses defaults.

**Evidence:** `query.service.ts` lines 75-100.

---

### Step 2: HTTP Request and Auth

**Files:**
- `src/app/core/services/query.service.ts`
- `src/app/core/interceptors/auth.interceptor.ts`
- `src/environments/environment.ts` / `environment.prod.ts`

**HTTP call:**
```
POST http://localhost:8005/v1/query          (dev)
POST https://eb7o5qf02e.execute-api.ap-south-1.amazonaws.com/v1/query  (prod)
```

**Headers sent:**
- `Authorization: Bearer {jwt}` — Business Service validates this before proxying
- `Content-Type: application/json`

**Auth behavior for AI query requests:**
The browser never sends CE service credentials. Angular calls the authenticated Business Service proxy. Business Service validates the JWT, injects `business_id` and `user_id`, then calls Context Engine with the server-side CE API key.

**Retry:** No automatic browser retry on `POST /v1/query`. The query path is kept non-retrying until ingress-level idempotency exists for future side-effecting tools.

**Evidence:** `query.service.ts`, Business Service `api/v1/user/query_routes.py`, and the Mangum production entrypoint `handler.py`.

---

### Step 3: Context Engine Entrypoint

**Files:**
- `context_engine/app.py` — stable FastAPI import surface only
- `context_engine/bootstrap/app_factory.py` — app construction
- `context_engine/bootstrap/lifespan.py` / `runtime_warmup.py` / `middleware.py` — startup, shutdown, warmup, edge middleware
- `context_engine/security/auth.py` / `startup_guards.py` — API-key dependency and non-local startup safety
- `context_engine/api/routers/query.py` — route definition
- `context_engine/handler.py` — bridge to service layer

**Route:** `POST /v1/context-engine`
**Auth:** `_verify_api_key` dependency checks `X-API-Key` against `CE_API_KEY` env var. Empty `CE_API_KEY` is allowed only for local/dev/test convenience. During app startup, CE fails loudly in non-local environments when `CE_API_KEY` is missing, so an AWS/PoA secret drift cannot deploy a healthy unauthenticated CE.
**Validation:** FastAPI auto-validates against `Request` Pydantic model. Defaults applied: `domain="all"`, `tier="free"`, `response_mode="auto"`, `debug=False`.

**Call chain:**
```
query.py: context_engine_handler(mcp_request, request)
  -> trace_id = request.state.trace_id  (set by LoggingMiddleware)
  -> handler.py: process_conversational_query_request(mcp_request, trace_id)
    -> setup_request_context(trace_id, business_id, session_id)
    -> container = ContainerManager.get_container()
    -> service = container.cache_interceptor()   <-- selects exact hit, semantic hit recipe, or conversational query recipe
    -> return await service.process_request(request, trace_id)
```

**Critical:** The conversational query handler calls `cache_interceptor()`, not a recipe processor directly. CacheInterceptor is Phase 0: exact cache hits return a cached response bundle, Tier 2 semantic hits run `conversational_semantic_cache_continuation`, and misses/bypasses run `conversational_query`. Structured extraction calls `structured_extraction.processor` directly because it does not use conversational response caching.

**Deployment safety:** CE and MCP both reject local deterministic LLM providers in non-local environments. `LLM_PROVIDER=local` (CE) and the MCP local provider path are only allowed in local/dev/test, unless `ALLOW_LOCAL_LLM_PROVIDER_FOR_TESTS=true` is explicitly set for controlled test harnesses.

**Evidence:** `handler.py`, `query.py`, `bootstrap/*`, `security/*`, CE `core_infra_container.py`, CE `di/infra/*`, MCP `executor/llm/*`.

---

### Step 4: Cache Architecture (Four Layers)

The Context Engine uses a four-layer cache architecture. Each layer protects a different expensive operation at a different point in the pipeline.

**Files:**
- `cache/interceptor.py` — Orchestrates Layer 2 + Tier 2 (wraps service)
- `cache/core/cache_scope.py` — CacheScope (`business_id + session_id + RequestExecutionSignature`)
- `cache/core/request_execution_signature.py` — response correctness signature for filters, tools, policy, KB IDs, and response shape
- `cache/response/exact_cache.py` — Layer 2 dedup guard
- `cache/response/tiered_cache.py` — Tier 1 exact + Tier 2 session semantic orchestrator
- `cache/response/session_semantic_cache.py` — Tier 2 session semantic cache
- `cache/response/eligibility.py` — Cacheable query classifier + hard-entity guardrail
- `cache/tool/mcp_tool_cache.py` — Layer 1 tool result cache (semantic + exact)
- `cache/core/similarity_evaluator.py` — Reusable semantic matching primitive
- `fusion/prompt/message_builder.py` — Layer 0 prefix caching (message ordering)

```
┌─────────────────────────────────────────────────────────────────┐
│  Layer 0: Provider Prefix Cache (automatic, every request)       │
│  ├─ Stable SystemMessage (Layers 1-7) cached by LLM provider   │
│  ├─ Saves: 50-90% on first 800+ input tokens                   │
│  └─ No application code — OpenAI/Anthropic handle it            │
│                                                                  │
│  Layer 1: Tool Result Cache (inside Phase 1c, per tool call)     │
│  ├─ Search tools: semantic similarity on query embeddings        │
│  ├─ Non-search tools: exact args hash                            │
│  ├─ Saves: 3-8s per similar tool call                            │
│  └─ Metadata/payload split, Lua atomic eviction                  │
│                                                                  │
│  Layer 2: Dedup Guard (Phase 0, every request)                   │
│  ├─ Exact match: business + session + request signature + query  │
│  ├─ TTL: 180s. Hit rate: ~5%. Catches page refreshes.            │
│  └─ HIT → instant return with stored/synthesized guard metadata  │
│                                                                  │
│  Tier 2: Session Semantic Cache (after Layer 2 miss)             │
│  ├─ Context-aware: embeds query + last 2 user messages           │
│  ├─ Scope key includes the same response signature as exact cache│
│  ├─ Hard-entity guardrail prevents hallucinations                │
│  ├─ Confidence-weighted merge from multiple cached turns         │
│  ├─ Citation scoring ranks chunks by proven LLM usage            │
│  ├─ HIT → skip Phase 1; LLM + Step 11.5 + Step 12 still run     │
│  └─ TTL: 1 hour. Threshold: 0.70. Max 20 entries per session.   │
└─────────────────────────────────────────────────────────────────┘
```

**Config:** `caching.semantic_cache.enabled` (default `true`), `caching.semantic_cache.ttl_seconds` (default `180`), `caching.session_cache.enabled` (default `true`), `caching.session_cache.similarity_threshold` (default `0.70`), `caching.session_cache.ttl_seconds` (default `3600`), `caching.tool_cache.default_ttl` (default `300`), `caching.tool_cache.similarity_threshold` (default `0.85`).

**Layer 2 (Dedup Guard) Flow:**
1. Check if cache is enabled. If disabled, passthrough with zero overhead.
2. Build `CacheScope`: `business_id + session_id + response_signature`.
   - `RequestExecutionSignature` includes response-correctness fields: `filters`, `active_tools`, `document_filenames`, `domain`, `tier`, `data_type`, `response_mode`, selected KB IDs, preferences/region, and the execution-policy fields that can change correctness (`allowed_tools`, `blocked_tools`, `max_tool_calls`, `require_tool`, `must_cite`, `max_response_tokens`, `llm_tier`).
   - This prevents same-session cache poisoning across project/document scopes, model tiers, tool choices, and KB selections.
3. Check `skip_cache` from execution policy or legacy metadata flag.
4. Inject recent user messages from Redis session memory (~1ms) for Tier 2 context-awareness.
5. `tiered_cache.get(request, scope)`:
   - Tier 1 exact match (Redis GET, <1ms). HIT → return instantly with full `ce_response.v1` shape.
   - Tier 2 session semantic (if enabled): eligibility check → embed context → similarity match → hard-entity guardrail → confidence-weighted merge. HIT → validate and attach payload to `request.metadata["session_cache_payload"]`.
6. If Tier 1 exact hit: CacheInterceptor reuses cached guard metadata or synthesizes `would_revalidate_cache` for pre-guard entries, dispatches a lightweight `cache_hit_served` hook, and skips the service.
7. If Tier 2 hit: CacheInterceptor selects `conversational_semantic_cache_continuation`. The recipe builds lightweight Pre-LLM context from cached evidence, runs the LLM with policy context, runs Step 11.5 on the new response using cached tool evidence, and dispatches normal Step 12 bookkeeping.
8. If miss: full pipeline runs. After response: fire-and-forget cache write (dedup + session semantic with citation-scored tool results and full grounding guard metadata).

Future guardrail: keep exact/semantic/miss selection inline while it is this small. If cache-hit recipe variants reach three or more branches, or selection depends on tenant/policy/vertical context, extract a `CacheHitRecipeSelector`.

**Data flow on Tier 2 hit:**
```
CacheInterceptor → inject recent messages → TieredCache.get()
  → Tier 1 miss → Tier 2: SessionSemanticCache.get()
    → HGETALL metadata → embed(query + context) → find_all_matches()
    → hard-entity guardrail per match → MGET payloads → merge + dedup + citation sort
  → attach to request.metadata → RecipeRequestProcessor
    → ConversationalSemanticCacheContinuationRecipe
    → SemanticCacheContextStep → build lightweight prompt
    → LLM phase (skip full conversational Pre-LLM) → Step 11.5 grounding guard
    → Step 12 post-LLM bookkeeping/eval hooks → return
```

**Evidence:** `cache/interceptor.py`, `cache/response/tiered_cache.py`, `cache/response/session_semantic_cache.py`, `cache/response/eligibility.py`, `cache/core/request_execution_signature.py`, `di/recipes/conversational_query.py`, `di/recipes/conversational_semantic_cache_continuation.py`, `pipeline/processor.py`, `pipeline/recipes/conversational_query/recipe.py`, `pipeline/recipes/conversational_semantic_cache_continuation/recipe.py`, `pipeline/steps/pre_llm/semantic_cache_context.py`.

---

### Step 5: Phase 1 Pre-LLM — Recipe-Owned Capability Profile

**Files:**
- `context_engine/di/recipes/conversational_query.py` — conversational query dependency container
- `context_engine/di/recipes/structured_extraction.py` — structured extraction dependency container
- `context_engine/pipeline/recipes/conversational_query/pre_llm_profile.py` — conversational query Pre-LLM profile
- `context_engine/pipeline/recipes/structured_extraction/pre_llm_profile.py` — structured extraction Pre-LLM profile
- `context_engine/pipeline/steps/run_pre_llm_profile.py` — recipe profile runner and output-contract validation boundary
- `context_engine/pipeline/steps/pre_llm/context_needs.py` — context-needs step
- `context_engine/pipeline/steps/pre_llm/context_loading.py` — session/resource loading step
- `context_engine/pipeline/steps/pre_llm/context_plan_refinement.py` — optional plan refinement + active focus step
- `context_engine/pipeline/steps/pre_llm/mcp_context_assembly.py` — MCPContext assembly step
- `context_engine/pipeline/steps/pre_llm/tool_execution.py` — MCP Server tool stage step
- `context_engine/pipeline/steps/pre_llm/prompt_build.py` — prompt construction step
- `context_engine/fusion/planning/context_needs_detector.py` — DeterministicContextNeedsDetector
- `context_engine/models/context_strategy.py` — ContextPlan, ContextStrategyTrace
- `context_engine/memory/context_loading/context_loader.py` — ContextLoader (session memory)
- `context_engine/memory/context_loading/parallel_context_loader.py` — ParallelContextLoader
- `context_engine/adapters/business_service/knowledge_base_client.py` — Business Service KB context/usage adapter
- `context_engine/memory/session_checkpoints/session_checkpoint_store.py` — SessionCheckpointStore

**Live architecture decision:** Pre-LLM is recipe-owned through named profiles. The conversational query profile currently runs:

```
ContextNeedsStep
  → ParallelStepGroup("context_loading")
      → SessionMemoryLoadingStep
      → KnowledgeBaseLoadingStep
      → CrossSessionLoadingStep
  → ContextPlanRefinementStep
  → MCPContextAssemblyStep
  → ToolExecutionStep
  → PromptBuildStep
```

After a profile completes, `RunPreLLMProfileStep` validates the route-specific output contract. Conversational query must produce `mcp_context`, `tool_result`, `langchain_memory`, and non-empty prompt messages inside `PreLLMResult`. Structured extraction must produce `mcp_context` and `tool_result`, but does not need prompt messages or session memory.

This is intentionally not YAML-driven yet. `pipeline/registry.py` is the passive future seam for config-driven step resolution, but current runtime uses explicit Python recipes because the sequence is easier to test, debug, and review while the number of real pipeline variants is small.

**Config:** `session_memory.ttl_seconds` (259200 = 72h), `memory.max_token_limit` (4800), `kb.business_service_url` (localhost:8005), `kb.resolve_timeout` (2.0s), `kb.default_token_budget` (2000), `context_needs.cross_session.enabled` (true), `context_needs.kb_candidate_detection.enabled` (true), `context_loading.cross_session.max_checkpoints` (3).

**Sub-step 5.0: Context Needs Detection** (`DeterministicContextNeedsDetector.detect()`):

Runs BEFORE any expensive loading. Deterministic, <1ms, no LLM call.

1. **Query type classification** — regex-based, high-precision:
   - `follow_up`: "tell me more", "expand on that", "what about" (short queries ≤10 words)
   - `comparative`: "compare", "contrast", "versus", "similar to" OR cross-session reference detected
   - `generative`: "draft", "write", "create", "generate", "prepare"
   - `analytical`: "analyze", "assess", "evaluate", "risk", "red flags"
   - `factual`: default when no other pattern matches
   - **DESIGN TARGET:** Add a dedicated referential follow-up / focus-continuation path for queries like "this case", "that document", "the order of events here", and "what happened next in this one" when prior turns or tool results establish a high-confidence focal document.

2. **Cross-session detection** — phrase matching for explicit references:
   - "last session", "previous document", "earlier today", "same as before"
   - "compare with last time", "similar to the previous contract"
   - Sets `needs_cross_session: true` → Step 5b will load cross-session memory

3. **Document scope detection** — field check:
   - `filters.document_id` present → `is_document_scoped: true`
   - Deterministic pre-load document scoping is intentionally conservative because it runs before session memory is loaded. Active focus is resolved later in Step 5e and can influence the refiner and auto-materialized provider args without triggering a speculative second loader pass.

4. **KB candidate detection** — phrase matching:
   - "template", "checklist", "style guide", "same format"
   - Sets `candidate_kb_needed: true` → triggers auto-apply ambient KB loading (Step 5c Path 2)

5. **LLM refinement gate** — derived from query_type + KB signal:
   - `should_refine_with_llm = true` when:
     - `query_type in ("follow_up", "comparative")`, OR
     - `query_type == "generative" AND candidate_kb_needed == true`
   - For `factual`, `analytical`, and most `generative` queries: `false` → no LLM call in Step 5d
   - This gates the optional ContextPlanRefiner (Step 5d) to only run on ambiguous queries

6. **Budget planning** — rules-based allocation per query type:

| Query Type | Evidence % | History % | KB % | Layout Hint |
|---|---|---|---|---|
| `factual` | 70% | 10% | 10% | `evidence_first` |
| `comparative` | 55% | 15% | 10% | `brief_plus_evidence` |
| `generative` | 45% | 20% | 25% | `brief_plus_evidence` |
| `follow_up` | 50% | 30% | 10% | `standard` |
| `analytical` | 60% | 15% | 10% | `brief_plus_evidence` |

Output: `ContextPlan` dataclass with all signals above, attached to `MCPContext.context_strategy` as `ContextStrategyTrace`.

**Sub-step 5a: Session Memory** (`ContextLoader.load_session_context()`) — ALWAYS runs:
1. Loads from Redis using `business_id:session_id:user_id` composite key (~1-5ms).
2. Creates LangChain `ConversationSummaryBufferMemory` with `max_token_limit=4800`.
3. If Redis key missing: attempts MongoDB restoration from `session_memory_checkpoints` collection.
4. If MongoDB also empty: creates empty memory (no crash).
5. Returns `langchain_memory` + `session_context` dict.

**Sub-step 5b: Cross-Session Memory** (`ParallelContextLoader._load_cross_session_memory()`) — CONDITIONAL:
1. **Guard:** Only runs if `context_plan.needs_cross_session = true` AND `context_loading.cross_session.enabled = true`.
2. When skipped (95% of queries): 0ms, 0 tokens. `asyncio.gather` completes in ~1-5ms (Redis only).
3. When it runs: MongoDB aggregation pipeline with `$match` (excludes current session via `$ne`), `$project` (summary + turn_count + last_updated only), `$sort` (descending), `$limit(3)`.
4. No Python-side sorting. No loading all sessions into memory.
5. Returns max 3 cross-session memory aggregated into `cross_session_context` string.

**Sub-step 5c: KB Entries** (conditional — `BusinessServiceKnowledgeBaseClient`) — TWO PATHS:

**Path 1: User-selected KB** (explicit UI selection):
1. **Guard:** `request.metadata.kb_entry_ids` is present and non-empty.
2. Calls `POST /v1/business/{id}/knowledge-base/resolve` with `entry_ids` and full `token_budget` (2000).
3. All entry types allowed (policies, templates, checklists, exemplars, etc.).
4. 3 retries with exponential backoff. Propagates `trace_id` for cross-service correlation.

**Path 2: Detector-triggered auto-apply KB** (NEW):
1. **Guard:** `context_plan.candidate_kb_needed = true` AND no user-selected `kb_entry_ids`.
2. Calls same `/resolve` endpoint with `auto_apply_only=true` and `entry_types=["policy","style_guide","terminology"]`.
3. Reduced token budget (900) and max 3 entries — intentionally conservative.
4. Only loads ambient entries the user configured as auto-apply. NO templates, checklists, or exemplars (those require explicit UI selection).
5. CE-side `_filter_resolved_entries()` double-checks `auto_apply=True` and entry type constraints — defense in depth for rolling deploys.

**Path 3: No KB signal** (95% of queries):
1. Neither `kb_entry_ids` nor `candidate_kb_needed` → no KB loading. 0ms, 0 tokens.

**Config:** `kb.auto_apply_token_budget` (900), `kb.auto_apply_max_entries` (3), `kb.default_token_budget` (2000).

**Sub-step 5d: Optional ContextPlan Refinement + Effective Query** (`ContextPlanRefiner`) — CONDITIONAL:
1. **Guard:** Only runs if deterministic `ContextPlan.should_refine_with_llm=true` and the user did not explicitly select `active_tools`.
2. Gate is intentionally narrow: `query_type in ("follow_up","comparative")` OR `query_type=="generative" AND candidate_kb_needed=true`.
3. Uses fast LLM role with the original query, deterministic plan, session summary, last 4 messages, document filenames, and the resolved `active_focus` object when one exists.
4. Returns structured JSON: `effective_query`, `confidence`, `intent`, `candidate_kb_needed`, `layout_hint`, short `reason`.
5. Safety checks before mutating `request.query`: confidence >= 0.6, 3-600 chars, no entity/document drift from session context.
6. Deterministic pre-load booleans remain authoritative. If refinement discovers context that was not loaded, it is recorded in trace, not loaded by a speculative second pass.
7. Original query and apply/reject reason are preserved in `context_strategy.refinement`.
8. If working memory holds a high-confidence singular focal document, the refiner may inject the focal document ID, display filename, or already-observed entity markers into `effective_query` so downstream retrieval gets a more self-contained query instead of a pronoun-heavy one.
9. The refiner must only use anchors already present in request filters, uploaded document filenames, recent tool results, accepted focus state, or session context. It should never invent document names or entities.
10. Example target rewrite:
    - user query: `Summarize the order of events in this case`
    - active focus: `05_HR_Policy_and_Incident_Review_Packet.docx`
    - effective query: `Summarize the chronological order of events in 05_HR_Policy_and_Incident_Review_Packet.docx`
11. If focus state is multi-document, the rewrite should make that explicit instead of collapsing to one file, for example: `Compare the order of events across the HR packet and the supervisor memo.`
12. This is the safest leverage point because it improves tool selection, retrieval relevance, cache keys, and downstream prompt grounding without hardcoding vertical logic into CE.

**Sub-step 5e: Active Focus / Working Memory** (`ActiveFocusResolver`) — CURRENT RUNTIME:
1. Resolves a request-local `active_focus` object from data already loaded for this turn. It does not perform another retrieval or database lookup.
2. Current priority order for focus derivation:
   - explicit filename mention in the current query
   - explicit `filters.document_id`
   - a single `document_filenames` value on the request
   - recent message `ce_meta` with document IDs or referenced filenames
   - filenames found in recent message content
   - filenames found in the rolling conversation summary
3. Current response-safe shape:
   - `focus_type`: `document | multi_document`
   - `document_id`
   - `document_filename`
   - `document_filenames`
   - `entity_markers`
   - `source`: `query_filename | request_filters | request_document_filenames | history_meta | history_content | summary`
   - `confidence`
   - `last_confirmed_turn`
4. Accepted focus state is attached to `mcp_context.memory["active_focus"]` and to the public `context_strategy.active_focus` trace.
5. The refiner receives active focus as context; Step 8 auto-materialized provider args can inherit a focused `document_id` when the focus is singular and no explicit filter was already provided.
6. If no focus is confident enough, it stays unset rather than forcing a guess.

Sub-steps 5a, 5b, 5c run via `asyncio.gather` with per-task timeouts (2s default). On 95% of queries (no cross-session, no KB needed), gather completes in ~1-5ms instead of ~50-200ms.

**Data read:** Redis (session memory), MongoDB (cross-session memory from session checkpoints, conditional), Business Service HTTP (KB entries, conditional).
**Data passed forward:** `langchain_memory`, `session_context`, `ParallelLoadResult`, refined `ContextPlan` (attached to MCPContext), and optional `active_focus` working-memory state.

**Evidence:** `pipeline/recipes/conversational_query/pre_llm_profile.py`, `pipeline/recipes/structured_extraction/pre_llm_profile.py`, `pipeline/steps/pre_llm/*`, `fusion/planning/context_needs_detector.py`, `fusion/planning/context_plan_refiner.py`, `fusion/planning/active_focus_resolver.py`, `memory/context_loading/parallel_context_loader.py`, `adapters/business_service/knowledge_base_client.py`, `memory/session_checkpoints/session_checkpoint_store.py`.

---

### Step 6: Eliminated — Standalone Query Rewrite

Standalone rewrite was folded into Step 5d as ContextPlan refinement. This removes a rewrite-only LLM stage and uses the same optional fast-model call to refine downstream query interpretation, layout hints, KB candidate signal, and trace metadata.

**Evidence:** `pipeline/recipes/conversational_query/pre_llm_profile.py`, `pipeline/steps/pre_llm/context_plan_refinement.py`, `fusion/planning/context_plan_refiner.py`, `models/context_strategy.py`.

---

### Step 7: Phase 1 Pre-LLM — MCP Context Assembly

**Files:**
- `context_engine/fusion/assembly/mcp_context_assembler.py` — DefaultMCPContextAssembler
- `context_engine/fusion/assembly/kb_resolution_mapper.py` — map_raw_kb_to_resolved_context
- `context_engine/models/mcp_context.py` — MCPContext
- `context_engine/models/execution_policy.py` — ExecutionPolicy

**What happens:**
1. Extracts HumanMessages from chat history.
2. Maps raw KB entry dicts to `ResolvedKBContext` typed contract (policies, style_guides, terminologies, templates, checklists, exemplars).
3. Injects cross-session cross-session memory into `MCPContext.memory["previous_session_context"]`.
4. Parses `ExecutionPolicy` from `request.metadata.execution_policy` (safe — returns defaults on any error).
5. Attaches accepted refinement metadata to `mcp_context.memory["query_rewrite"]` for backward-compatible prompt enrichment.
6. Attaches accepted working-memory focus to `mcp_context.memory["active_focus"]` and `context_strategy.active_focus` when Step 5e resolves one.

**MCPContext structure produced:**
```
MCPContext:
  request          -> Request with original or accepted effective query
  session_id       -> from request
  history          -> HumanMessages from chat memory
  summary_memory   -> rolling summary string from langchain_memory
  resources        -> [] (empty, future-ready)
  memory           -> { previous_session_context, query_rewrite, active_focus }
  kb_context       -> ResolvedKBContext (typed buckets)
  policy           -> ExecutionPolicy (defaults if not provided)
  response_mode    -> request.response_mode or "auto"
  active_focus     -> optional response-safe focus under memory + trace
```

**Evidence:** `mcp_context_assembler.py` lines 39-95.

---

### Step 8: Phase 1 Pre-LLM — MCP Tool Discovery and Execution

**Files:**
- `context_engine/adapters/mcp_server/adapter.py` — MCPServerToolStageAdapter.run_tools_async()
- `context_engine/adapters/mcp_server/transport/multi_server.py` — MultiServerTransport (persistent Streamable HTTP sessions)
- `context_engine/adapters/mcp_server/discovery/loader.py` — MCPToolLoader (with CE-side definition cache)
- `context_engine/adapters/mcp_server/selection/selector.py` — LLMToolSelector (ContextPlan-aware advisory hints)
- `context_engine/adapters/mcp_server/execution/invoker.py` — ToolInvoker (Layer 1 cache + deadline-aware)
- `context_engine/adapters/mcp_server/materialization/artifact_board.py` — in-request artifact board + admission control
- `mcp_server/tools/tool_gateway.py` — register_tool_gateway (server side)
- `mcp_server/executor/tool_executor.py` — ToolExecutor (server side)
- `mcp_server/app.py` — Streamable HTTP `/mcp`

**Config:** `mcp.servers.default.url` (http://127.0.0.1:8001/mcp), `mcp.servers.default.transport` (http), `mcp.request_deadline_seconds` (20), `mcp.tool_discovery.timeout_seconds` (3), `mcp.tool_discovery.cache_ttl_seconds` (300), `mcp.tool_selection.timeout_seconds` (8), `mcp.tool_execution.timeout_seconds` (18).

**Deadline budget:** All sub-steps share a 20s request deadline under the live Business Service proxy path. Each sub-step gets a bounded timeout via `_bounded_timeout(deadline, cap, min_required)`. If remaining budget is below `min_required`, the step is skipped with a warning. This prevents any single sub-step from consuming the entire request budget and preserves headroom for Pass 1 synthesis and optional Pass 2 refinement.

**Timeout chain math:** Live config currently uses `mcp.request_deadline_seconds=20`, `llm.timeout_seconds=45`, and Business Service query ingress `context_engine_query_timeout_seconds=55`. That is intentionally tight but still coherent: Step 8 can consume at most 20s, leaving up to 35s before the 55s proxy ceiling. The Pass 1 LLM timeout is 45s as an upper bound, but under the live proxy path the effective remaining wall-clock after Step 8 is smaller. Engineers should treat the 20s MCP deadline as deliberate headroom protection, not a stale mismatch to "correct" upward without reworking the whole ingress SLA.

**Sub-step 8a: Transport + Tool Discovery**
1. `MultiServerTransport` maintains persistent MCP `ClientSession` per server via the official MCP Python SDK. Sessions reused across requests — no per-request connection setup. Reconnects automatically on transport error (`__aexit__` closes sessions, next `__aenter__` reconnects).
2. Transport: Streamable HTTP (`/mcp` endpoint) in production. The fresh P0A path intentionally does not keep SSE as a runtime alternate.
3. CE-side tool definition cache: raw MCP definitions cached by `(server, business_id, domain, tier)` key, 5-minute TTL, max 256 entries, async lock for thread safety. LangChain wrappers rebuilt per request (no stale session references). Cache bypassed when `active_tools` is set (newly created/toggled tools honored immediately).
4. Calls `get_available_tools(domain, tier, business_id)` via MCP protocol. Cache hit: 0ms. Cache miss: ~20-50ms MCP round-trip.
5. MCP Server's tool_gateway queries `ToolRegistry` (MongoDB `mcp-server.tools` with in-memory cache).
6. Returns tool definitions with rich metadata preserved on LangChain wrappers: `category`, `tier`, `vertical`, `tags`, `selection_hint`, `usage_examples`, `similar_tools_note`, `success_criteria`, `input_contract`, `provides`, `requires`, `output_artifacts`, `timeout_class`, `side_effect`.
7. Discovery timeout: bounded by deadline, cap 3s, min_required 0.25s. On timeout: empty result + `TOOL_DISCOVERY_TIMEOUT` warning.

**Sub-step 8b: Policy Filtering**
1. If `policy.allowed_tools` is set: filter to only those tools (whitelist).
2. If `policy.blocked_tools` is set: remove those tools (blacklist, takes precedence).
3. If no tools remain after filtering: `NO_TOOLS_AVAILABLE` warning, return empty result.

**Sub-step 8c: Tool Selection**

**Path 1: Frontend-specified tools** (`active_tools` provided):
- Validate against available tools. Warn on invalid tools (`INVALID_ACTIVE_TOOLS`).
- Build tool_calls directly with query injected into args.
- Skip LLM selection entirely (~500ms + $0.001 saved).
- Tools marked `selection_visibility="explicit_only"` are ONLY available through explicit selection. CE does not infer this from slug prefixes.

**Path 2: LLM auto-selection** (no `active_tools`):
1. Exclude tools whose metadata says `selection_visibility="explicit_only"`.
2. **ContextPlan-aware advisory ranking** (not filtering):
   - `_preferred_categories_for_strategy()` maps query_type to preferred tool categories:
     - `factual`/`follow_up` → `["search", "lookup"]`
     - `analytical`/`comparative` → `["analysis", "search", "lookup"]`
     - `generative` → `["generation", "search", "analysis"]`
   - `_rank_tools_for_strategy()` sorts tools: preferred categories first, original order preserved within each category. LLM still sees ALL tools — ranking is advisory, not a hard filter.
   - `_tool_selection_hint()` passes `query_type`, `layout_hint`, and `preferred_categories` to the selector as advisory context in the LLM prompt.
3. LLM tool selection via `bind_tools()`:
   - Input: query + conversation history (HumanMessage + plain AIMessage) + summary + document filenames + selection hint
   - The selector prompt is vertical-agnostic: no hardcoded tool names or domain logic. Tool routing comes from tool metadata.
   - Output: AIMessage with tool_calls
   - Timeout: bounded by remaining deadline, cap 8s, min_required 0.75s.
   - On timeout: empty tool_calls + `TOOL_SELECTION_TIMEOUT` warning (fail-open).
   - On error: empty tool_calls + `TOOL_SELECTION_FAILED` warning (fail-open).

**Sub-step 8d: Dedup + Policy Cap**
1. Collapse identical tool calls (same name + same args). Prevents LLM returning the same tool 5x.
2. Cap to `policy.max_tool_calls` (default 3, max 10).
3. Inject `request.filters` (for example `document_id`, `document_ids`, `project_id`) into tool call args. This is the CE-side half of project/document-scoped querying; MCP tool schemas and handlers must still declare and consume those fields.

**Sub-step 8e: Evidence Planning**

CE plans evidence after selected tool calls are prepared and before MCP provider execution:

1. Build `EvidencePlan` from selected tool contracts and available provider metadata.
2. Required `evidence_chunks` consumers are planned deterministically from `requires`, `provides`, trusted scope, provider input schema, budget, and policy.
3. Optional `evidence_chunks` consumers use a strict JSON LLM planner only when trusted document/project scope exists. Output is validated against selected tools, provider catalog, accepted artifacts, source, budget, and sufficiency.
4. Passive `document_filenames` and filename-only active focus are labels for relevance judgment only; they are not retrieval scope.
5. Providers must support the exact planned scope fields. For example, `document_ids=[]` can only be planned through a provider that accepts `document_ids`.
6. Required and optional nodes sharing artifact/provider/source/scope dedupe into one provider call and merge target consumers plus strongest sufficiency.
7. If the planner is missing, malformed, over budget, blocked by policy, or scope is missing, CE records a typed planning status such as `planner_invalid`, `scope_required`, `provider_unavailable`, `budget_exceeded`, or `policy_blocked`. CE does not guess evidence.
8. The response-safe trace is stored in `context_strategy.actual.evidence_plan`, with status/mode/node count alongside tool/artifact traces.

**Sub-step 8f: Tool Execution (Layer 1 Cache + Artifact-Aware Scheduling)**

Before executing each cache-eligible tool, `ToolInvoker` checks `MCPToolCache`:
- **Search tools** (`document_search`): semantic similarity matching on query embeddings within document scope. Hit = cosine similarity ≥ 0.85. Metadata/payload split — HGETALL fetches only embeddings, payload fetched on confirmed hit.
- Search cache scope includes `document_id`, `document_ids`, and `project_id` when present, so project/document-scoped retrieval results do not cross-pollinate.
- **Non-search tools**: exact args hash. Deterministic, zero false positives.
- Cache hit: return cached ToolMessage immediately (0ms vs 3-8s).
- Cache miss: execute tool via MCP Server, cache result with embedding (fire-and-forget).
- Runtime artifact calls skip Layer 1 cache. If CE injects upstream artifacts into a tool call, exact-cache lookup/write is disabled for that call to avoid giant cache keys and stale artifact-specific analysis.

MCPServerToolStageAdapter now has CE evidence-plan application plus an in-request artifact board for selected tools that declare metadata:
1. Tool metadata may declare `provides` artifact types, e.g. `document_search -> evidence_chunks`.
2. Tool metadata may declare `requires` artifact types plus `input_contract.accepted_context`, e.g. analyzers accept `evidence_chunks` with `max_tokens`, `max_items`, and `prefer: top_ranked`.
3. **Evidence-plan application**: CE inserts planned provider calls before consumers, records sufficiency requirements on target calls, and skips legacy optional evidence auto-materialization when a CE plan exists or planner setup is invalid.
4. **Non-evidence auto-materialization**: Before DAG scheduling, CE can still check if any selected tool requires a non-evidence artifact that no selected/planned tool provides. If so, CE auto-inserts the best available safe provider tool. Rules:
   - Only tools with declared `side_effect: "none"` or `side_effect: "read"` are eligible for auto-insertion. Missing side-effect metadata is treated as unsafe.
   - Explicit-only tools are never auto-inserted. The rule is metadata-driven through `selection_visibility`, not name-prefix driven.
   - Max 1 auto-insertion per request (config: `mcp.auto_materialization.max_insertions`) and never beyond `ExecutionPolicy.max_tool_calls`.
   - Auto-inserted tools receive only the effective request query and generic `request.filters` (`document_id`, `project_id`, or future scoped filters). CE does not copy artifact payloads, secrets, or tool-specific fields.
   - Provider dependencies must already be satisfiable from selected providers; CE does not recursively invent a hidden multi-step plan.
   - Prefer providers with fewer `requires` of their own after the safety checks pass.
   - Traced in `context_strategy.actual.auto_inserted_tools`.
   - Config-gated: `mcp.auto_materialization.enabled` (default: true).
5. CE derives execution batches from `requires/provides`, not hardcoded tool names:
   - If no selected tool declares artifact metadata, execution remains the old single parallel batch.
   - If selected tools include provider/consumer dependencies, providers run first, artifacts are extracted into the board, consumers run after admission control.
6. Artifact admission is generic:
   - the artifact declares `schema_version` and `rank_by`
   - the consumer declares `target_arg`, `max_tokens`, `max_items`, and `prefer`
   - CE truncates/sorts by declared metadata only; it does not know vertical semantics
7. Sufficiency is enforced before consumer execution. If required evidence returns fewer than `min_items` and `on_insufficient="block"`, the consumer returns `EVIDENCE_INSUFFICIENT` instead of running on weak evidence.
8. CE records artifact trace fields in `context_strategy.actual`: `artifact_count`, `artifact_types`, `artifact_admission_count`, `artifact_truncation_count`, `tool_graph_phases`, `tool_artifacts`, `artifact_admissions`, `auto_inserted_tools`, and evidence-planning fields.
9. MCP durable execution logs sanitize artifact payloads. `mcp-server.tool_executions.input` stores artifact metadata (`artifact_id`, producer, schema version, token estimate, item count, truncation), not raw document snippets.

For each admitted tool call, MCPServerToolStageAdapter calls `execute_tool()` on MCP Server via MCP protocol:
1. **tool_gateway.py** performs access control: tier check (`is_available_for_tier`), domain check (`is_available_for_vertical`).
2. **tool_executor.py** loads tool from registry, routes by `implementation_type`:
   - `TEMPLATE`: resolvers enrich input → validate JSON schema → fill prompt template → call LLM → return
   - `NATIVE`: validate → resolvers enrich → handler.execute() (e.g., document_search does vector search)
3. Logs execution to `mcp-server.tool_executions` collection with artifact payload sanitization.
4. Updates tool analytics through atomic raw counters (`total_executions`, `total_successes`, `total_latency_ms`). `success_rate` and `avg_latency_ms` are derived on read.
5. Performance alerting: warning at 8s, error at 25s.
6. Execution timeout: bounded by remaining deadline, cap 18s, min_required 1s. On timeout/deadline exhaustion: `TOOL_EXECUTION_SKIPPED` warning.

**Sub-step 8g: Retrieval Recovery (deadline-aware)**

If ALL tool results are empty AND user didn't manually pick tools:
1. Resolve retrieval tool from metadata: first by `category: "search"` from tool definitions, then by configured `fallback_tools` list. No hardcoded tool names in runtime logic.
2. Check remaining deadline budget (min 5s required for recovery). If insufficient: `RETRIEVAL_RECOVERY_SKIPPED` warning.
3. If retrieval tool wasn't tried: try it with original query (bounded by remaining deadline).
4. If still empty: use fast LLM to generate 3 alternative queries (2s timeout, bounded by deadline). Run retrieval tool with each in parallel.
5. If any alternative finds results: use those. Emit `RETRIEVAL_RECOVERY_USED` warning.
6. If all fail or deadline exhausted: return empty results, LLM responds honestly. Emit `RETRIEVAL_RECOVERY_EXHAUSTED` or `RETRIEVAL_RECOVERY_SKIPPED` warning.

**Config:** `mcp.retrieval_recovery.tool_categories` (["search"]), `mcp.retrieval_recovery.fallback_tools` (["document_search"]), `mcp.retrieval_recovery.generation_timeout_seconds` (2), `mcp.retrieval_recovery.min_budget_seconds` (5).

**Current focus-aware retrieval behavior:**
1. Evidence planning and compatibility materialization may use high-confidence `active_focus.document_id` or `active_focus.document_ids` when no explicit request filter exists. Filename-only focus is a label and does not authorize retrieval.
2. Explicit request filters still win. Active focus is only a fallback for auto-materialized provider base args and does not mutate the original user request.
3. Focus state is traced in `context_strategy.active_focus` so debugging can distinguish explicit document scope from working-memory focus.

**DESIGN TARGET: Remaining focus-aware retrieval hardening**
1. Singular-focus queries should have a retrieval trust gate:
   - if top evidence comes from multiple unrelated documents
   - and the query/refiner/focus state indicate one focal document
   - then runtime should treat the result as misscoped, retry narrowed, and only then continue.
2. Search telemetry should record vector/text/lexical attempts, result counts, top scores, threshold rejects, and whether focus scope was applied. Today the logs show which layer won, but not why earlier layers failed silently.
3. Focus-aware tool-cache keys should be reviewed after more live traces. Current scope covers explicit `document_id`, `document_ids`, and `project_id`; future focal-state fingerprints may still be useful for ambiguous follow-ups that only have filename/entity anchors.

**Sub-step 8h: Post-processing**
- `ToolResultProcessor`: filters low-relevance chunks (below `aoss_threshold` of 80.0).
- Returns `ToolStageResult` with `selection_message`, `tool_calls`, `tool_result_messages`, `execution_warnings`.

**Data read:** MCP Server MongoDB (tool definitions via cache), Business Service MongoDB (document_chunks for native search).
**Data passed forward:** ToolStageResult (tool results as LangChain ToolMessages).

**Why this matters:** Step 8 is the intelligence bridge between CE's context plan and MCP's tool execution. The current design follows the same production direction as MCP structured tool output (`outputSchema` / `structuredContent`), graph-style state transitions, and agent tracing/guardrail patterns: tools declare contracts, orchestration records state, and runtime payloads are bounded before reaching downstream prompts.

**Evidence:** `adapters/mcp_server/adapter.py`, `adapters/mcp_server/delegates.py`, `adapters/mcp_server/transport/*`, `adapters/mcp_server/discovery/*`, `adapters/mcp_server/selection/*`, `adapters/mcp_server/preparation/*`, `adapters/mcp_server/execution/*`, `adapters/mcp_server/materialization/*`, `adapters/mcp_server/recovery/*`, `adapters/mcp_server/postprocessing/*`, `mcp_server/tools/tool_gateway.py`, `mcp_server/models/tool.py`, `scripts/seed_tools.py`.

---

### Step 9: Phase 1 Pre-LLM — Prompt Assembly

**Files:**
- `context_engine/fusion/prompt/prompt_builder.py` — PromptBuilder.synthesize()
- `context_engine/fusion/prompt/message_builder.py` — DefaultMessageBuilder
- `context_engine/fusion/prompt/prompt_composer.py` — PromptComposer (YAML-driven)
- `context_engine/fusion/optimization/smart_context_manager.py` — SmartContextManager
- `context_engine/models/context_strategy.py` — ContextPlan (budget source)

**Config:** `performance.max_context_tokens` (48000), `context_strategy.apply_budgets` (false — observability-only).

**Sub-step 9a: Context Optimization** (SmartContextManager):
1. Reads budget percentages from `ContextPlan` (attached to MCPContext):
   - `evidence_budget_pct` — how much of the 48K budget for tool results
   - `history_budget_pct` — how much for conversation history
   - `kb_budget_pct` — how much for KB entries
   - These vary by query type (factual gets 70% evidence, generative gets 25% KB)
   - Budget enforcement is gated by `apply_strategy_budgets` (default: false). When false, budgets are trace-only and legacy caps are preserved.
2. History window is driven by `ContextPlan.query_type` first, with a local keyword heuristic as fallback:
   - `follow_up` → 16 messages, `comparative` → 12, `analytical/generative` → 8, `factual` → 6
   - Fallback heuristic detects short referential queries ("what about that clause?") and overrides the plan upward if the plan underestimates
3. Summary budget is inversely proportional to retained history: 6% at 12+ messages, 10% at 8-11, 16% at 4-7, 20% at 0-3. This prevents summary and history from double-counting the same conversational context.
4. Tool result truncation prioritizes evidence-bearing provider tools over downstream synthesis tools. Priority is `(has_provides, category_rank)` where search=0, analysis=1, generation=2, lookup=3. Original chronological order is preserved in the final prompt after priority-based selection.
5. Variable per-request context (cross-session memory, ad hoc resources) is normalized into budgetable resource blocks by `PromptBuilder._build_variable_context_resources()` and routed through SmartContextManager. Only `business_description` stays in the stable prefix.
6. Counts tokens with tiktoken. Drops lowest-priority items to fit within budget.
7. Emits optimization warnings (TOOL_RESULT_TRUNCATED, HISTORY_TRUNCATED, SUMMARY_TRUNCATED, CONTEXT_BUDGET_EXCEEDED).
8. Updates `ContextStrategyTrace.actual` with tokens actually used per category.

**Sub-step 9b: System Prefix** (MessageBuilder.build_system_prefix()):
1. PromptComposer loads YAML templates and composes layered system prompt:
   - Layer 1: Identity
   - Layer 2: Persona (domain-specific)
   - Layer 3: Domain Expertise
   - Layer 4: Business Context (business_description only — stable per session)
   - Layer 4.5: KB Context — **ONLY ambient entries** (policies, style_guides, terminologies). Templates/exemplars/checklists deliberately excluded for Pass 2.
   - Layer 4.6: Citation requirement (if `policy.must_cite=true`, which is the default)
   - Layer 5: Behavioral Rules
   - Layer 6: Response Mode instructions
   - Layer 7: Tool Result Frame (injected into variable block, not stable prefix)
2. Document-scoped context appended if `filters.document_id` is present.
3. Cross-session memory and ad hoc resources are NOT in the stable prefix. They flow through the variable context block after SmartContextManager budgeting.

**Sub-step 9c: Evidence Brief** (PromptBuilder._build_evidence_brief()):
A compact programmatic preview of tool results is appended as a suffix on the HumanMessage. This gives the LLM a late-position grounding cue right next to the user query without breaking tool-call message adjacency. The brief includes: tool name, category, result count, top source filenames/pages, and a truncated summary. Capped at 900 chars (~225 tokens). Built from ToolMessage content metadata, not from raw text. Uses Step 8 tool metadata (`category`, `provides`) for labeling.

**Sub-step 9d: Final Message Assembly with Layer 0 Prefix Caching** (MessageBuilder.assemble_final()):

Messages are ordered to maximize LLM provider prefix caching:
```
[SystemMessage 1]   <- STABLE prefix: system prompt Layers 1-6 + KB (~800+ tokens)
                       Identical across all turns for the same domain + business.
                       OpenAI caches at 50% discount, Anthropic at 90% discount.

[SystemMessage 2]   <- VARIABLE context: cross-session memory + resources + summary + tool frame
                       Changes every turn. NOT cached by provider.
                       All content here went through SmartContextManager budgeting.

[chat history]      <- previous conversation turns (ContextPlan-driven window)
[HumanMessage]      <- current user query + evidence brief suffix
[AIMessage]         <- tool selection with tool_calls (synthesized if active_tools used)
[ToolMessage(s)]    <- tool execution results (evidence-priority truncation)
```

AIMessage -> ToolMessage adjacency enforced (OpenAI contract). If tool results exist but selection message is missing/mismatched, a synthetic AIMessage is built from the actual ToolMessage IDs.

**Data read:** All context pieces from previous steps + ContextPlan budgets + Step 8 tool metadata.
**Data transformed:** Raw context -> token-optimized, budget-allocated, evidence-prioritized message sequence.
**Data passed forward:** `List[BaseMessage]` ready for LLM invocation.

**Evidence:** `prompt_builder.py`, `message_builder.py`, `smart_context_manager.py`, `context_strategy.py`, `mcp_context_assembler.py`.

---

### Step 10: Phase 2 — LLM Invocation

**Files:**
- `context_engine/pipeline/executors/llm/default_llm_executor.py` — DefaultLLMExecutor
- `context_engine/pipeline/executors/llm/model_selector.py` — DefaultModelSelector
- `context_engine/pipeline/executors/llm/models.py` — ModelSelectionResult
- `context_engine/pipeline/processor.py + context_engine/pipeline/recipes/conversational_query/recipe.py` — orchestration

**Config:** `llm.model` (gpt-4.1), `llm.temperature` (0.1), `llm.timeout_seconds` (45), `llm.provider` (openai/bedrock), `llm.tier_timeouts.fast|standard|strong` (25/45/60), `llm.roles.fast`, `llm.roles.strong`.

**Flow:**
1. Read `ExecutionPolicy` from `MCPContext.policy` (or default policy when absent).
2. `DefaultModelSelector` selects a synthesis model tier from `policy.llm_tier`:
   - `fast` → fast role model
   - `standard` / unset → default synthesis model
   - `strong` → strong role model, falling back to default if no separate strong model is configured
3. Record model selection in `context_strategy.actual`: `llm_tier`, `llm_model_label`, `llm_timeout_seconds`. The same fields are emitted in `llm_invocation` telemetry metadata.
4. Check if `policy.max_response_tokens` is set. If so, bind `max_tokens=N` for this invocation only (doesn't mutate singleton).
5. `asyncio.wait_for(asyncio.to_thread(selected_model.invoke, messages), timeout=selection.timeout_seconds)` — runs in a thread so the event loop stays responsive.
6. Extracts `response_text` from `llm_response.content`.
7. Extracts `token_usage` from `llm_response.usage_metadata` (input, output, total). Handles both object-style and dict-style provider metadata (`input_tokens` / `prompt_tokens`, `output_tokens` / `completion_tokens`).
8. Returns `LLMResult(response_text, token_usage)`.

**On timeout:** Raises `LLMInvocationError` with stage="llm_invocation".
**On error:** Wraps in `LLMInvocationError` with cause chain.

**Data read:** Final message sequence from Step 9.
**Data produced:** Response text string + token usage metrics.

**Evidence:** `default_llm_executor.py`.

---

### Step 11: Phase 2.5 — KB Refinement (Conditional)

**Files:**
- `context_engine/pipeline/executors/kb_refinement/default_kb_refinement_executor.py` — Pass 2 orchestrator
- `context_engine/pipeline/executors/kb_refinement/constants.py` — prompts and defaults
- `context_engine/pipeline/executors/kb_refinement/context_blocks.py` — template/evidence context construction
- `context_engine/pipeline/executors/kb_refinement/response_parser.py` — structured JSON parsing
- `context_engine/pipeline/executors/kb_refinement/fact_validator.py` — source/fact preservation checks
- `context_engine/pipeline/steps/kb_refinement.py` — conversational query recipe step
- `context_engine/pipeline/processor.py + context_engine/pipeline/recipes/conversational_query/recipe.py` — recipe invocation + combined usage propagation
- `context_engine/di/context_engine_container.py` / `di/core_infra_container.py` — dedicated `refinement_llm` role

**Config:** `llm.roles.refinement.*`, `kb_refinement.timeout_seconds` (30), `kb_refinement.min_response_chars` (300), `kb_refinement.template_max_tokens` (6000), `kb_refinement.evidence_max_tokens` (2000), `kb_refinement.max_templates` (1), `kb_refinement.max_exemplars` (2), `kb_refinement.max_checklists` (1).

**Conditions for execution (ALL must be true):**
1. `kb_refinement_phase` is wired in DI (it is — always injected).
2. `mcp_context.kb_context` exists.
3. `should_refine()` returns true:
   - KB context has templates, exemplars, or checklists
   - Pass 1 response length >= 300 chars
   - response mode is text-like (`raw_json` / structured modes are skipped)
   - Pass 1 response does not look like a "no relevant results" / failure response
   - Pass 1 response is not already a structured JSON payload

**What Pass 2 is allowed to do:**
Pass 2 is a constrained formatting/compiler pass, not a second freeform reasoning pass. Pass 1 remains the source of truth for the answer; Pass 2 may improve structure and template conformance, but it is not allowed to silently degrade factual fidelity.

**Flow:**
1. `QueryKBRefinementStep` passes four things into refinement:
   - Pass 1 response text
   - `response_mode`
   - bounded `ToolMessage` evidence from Step 8/9
   - Pass 1 token usage for combined accounting
2. `DefaultKBRefinementExecutor` selects KB artifacts with deterministic precedence:
   - max 1 template
   - max 1 checklist
   - max 2 exemplars
3. Builds a bounded template block (hard cap: 6000 tokens). Overlong entries are truncated or skipped; truncation metadata is recorded.
4. Builds a bounded evidence reference from up to 3 surviving tool results:
   - tool name
   - summary
   - top source labels / citations
   - top 1-2 excerpts (now handles nested payloads: `data.analysis.findings`, `data.content.results`, etc.)
   - hard cap: 2000 tokens
5. Constructs Pass 2 prompt as:
   - SystemMessage: constrained refinement rules
   - SystemMessage: explicit JSON output contract
   - SystemMessage: `<template_context>`
   - optional SystemMessage: `<evidence_reference>`
   - HumanMessage: `<original_draft>`
6. Calls the dedicated `refinement_llm` role (default `gpt-4o-mini`, temperature 0.0) with its own timeout (`kb_refinement.timeout_seconds`).
7. Parses structured JSON response:
   - `refined_text`
   - `missing_template_fields`
   - `used_sources`
8. Programmatic validation runs before accepting the refinement:
   - canonicalized amount checks (currency symbols, percentages)
   - canonicalized date checks (multiple formats normalized to YYYY-MM-DD)
   - clause/section/reference checks
   - **named entity checks** (organizations, proper names, document titles)
   - **confidence scoring**: calculates `fact_preservation_score` (0.0-1.0) based on signal preservation ratio
   - Refinement accepted if confidence ≥ 0.85 AND no critical facts (amounts/dates) missing
9. On success: returns refined text with **combined** Pass 1 + Pass 2 token usage.
10. **Metrics recorded in `context_strategy.actual`:**
    - `kb_refinement_triggered`: bool
    - `kb_refinement_accepted`: bool
    - `kb_refinement_rejection_reason`: Optional[str]
    - `kb_refinement_confidence`: float (0.0-1.0)
    - `kb_refinement_template_coverage_pct`: float (0.0-1.0)
    - `kb_refinement_missing_fields`: List[str]
    - `kb_refinement_pass2_tokens`: int

**Failure / degrade-open behavior:**
- Parse failure → return Pass 1 unchanged (`KB_REFINEMENT_PARSE_FAILED`)
- Empty refined text → return Pass 1 unchanged (`KB_REFINEMENT_EMPTY`)
- Validation failure → return Pass 1 unchanged (`KB_REFINEMENT_VALIDATION_FAILED`)
- Timeout → return Pass 1 unchanged (`KB_REFINEMENT_TIMEOUT`)
- Unexpected exception → return Pass 1 unchanged (`KB_REFINEMENT_FAILED`)

This makes Pass 2 monotonic: it can improve structure, but it should not make the answer less trustworthy than Pass 1.

**Data read:** Pass 1 response text, selective KB artifacts from `mcp_context.kb_context`, bounded Step 8 tool evidence, Pass 1 token usage.
**Data transformed:** Text answer -> template-aligned answer with source-grounded refinement checks.
**Data produced:** Refined response text (or original Pass 1 text) + combined token usage metrics + KB refinement trace in `context_strategy.actual`.

**Evidence:** `pipeline/executors/kb_refinement/default_kb_refinement_executor.py`, `pipeline/executors/kb_refinement/context_blocks.py`, `pipeline/executors/kb_refinement/response_parser.py`, `pipeline/executors/kb_refinement/fact_validator.py`, `pipeline/steps/kb_refinement.py`, `pipeline/recipes/conversational_query/recipe.py`, `di/recipes/conversational_query.py`, `context_engine_container.py`, `core_infra_container.py`, `context_strategy.py`.

---

### 🛡️ Step 11.5: Answer Grounding Guard — **IMPLEMENTED**

> ✅ **STATUS: IMPLEMENTED — OBSERVATION MODE**
> Spec: `.kiro/specs/answer-grounding-guard/`
> This step runs synchronously as `AnswerGroundingStep` inside the conversational query recipe after KB refinement (Step 11) and before response envelope construction (Step 13). It is a pipeline step, not a separate deployable phase or network service.

**Files:**
- `context_engine/grounding/default_guard.py` — DefaultAnswerGroundingGuard
- `context_engine/grounding/mode_deriver.py` — GroundingModeDeriver
- `context_engine/grounding/evidence_extractor.py` — GroundingEvidenceExtractor
- `context_engine/grounding/models.py` — GroundingMode, GroundingAction, GroundingGuardResult
- `context_engine/grounding/protocols.py` — AnswerGroundingGuardProtocol
- `context_engine/grounding/evaluation/event_writer.py` — EvalEventWriter (PostTurnHookProtocol)
- `context_engine/grounding/evaluation/event_store.py` — MongoEvalEventStore
- `context_engine/pipeline/steps/answer_grounding.py` — conversational query guard step
- `context_engine/pipeline/executors/grounding/grounding_guard_executor.py` — shared no-IO guard executor
- `context_engine/pipeline/processor.py + context_engine/pipeline/recipes/conversational_query/recipe.py` — route processor and recipe step order
- `cache/interceptor.py` — exact cache hit metadata check

**Purpose:** Deterministic runtime truth contract. Evaluates whether the final LLM response is grounded in the evidence the CE actually retrieved. First version is **observation mode only** — annotates responses without modifying them.

**Pipeline position:**
```
Phase 2: LLM Invocation (Step 10)
    ↓
Phase 2.5: KB Refinement (Step 11) — conditional
    ↓
┌─────────────────────────────────────────────────────────────────┐
│  🛡️ Step 11.5: ANSWER GROUNDING GUARD (inline, not a phase)     │
│                                                                  │
│  1. Derive GroundingMode from existing CE signals                │
│  2. Extract evidence snapshot from tool results                  │
│  3. Run deterministic grounding checks                           │
│  4. Write result to context_strategy.actual                      │
│  5. (Observation mode: never modifies response text)             │
└─────────────────────────────────────────────────────────────────┘
    ↓
Step 13: Response Envelope Construction
    ↓
Phase 3: Post-LLM (Step 12) — async hooks emit eval events
```

**Grounding Mode Derivation** (deterministic, <1ms, no LLM call):

| Mode | Signals | Priority |
|---|---|---|
| `document_grounded` | `filters.document_id`/`project_id` present, `is_document_scoped=true`, search/analysis active tools | 1 (highest) |
| `kb_grounded` | KB entries selected (explicit or auto-apply), `kb_entries_loaded > 0` | 2 |
| `drafting` | `query_type == "generative"`, draft tool selected | 3 |
| `general_reasoning` | None of the above | 4 (fallback) |

Fixed priority: `document_grounded` > `kb_grounded` > `drafting` > `general_reasoning`.

**Deterministic Checks:**

| Check | Condition | Observation Action | Enforcement Action |
|---|---|---|---|
| Zero/ unusable evidence | `document_grounded` + `usable_evidence_count == 0` | `would_refuse` | `refuse` |
| Required tool failure | Required/active document tool fails in `document_grounded` mode | `would_refuse` | `refuse` |
| Scope mismatch | Filter present but tool result metadata shows scope not applied | `would_qualify` | `qualify` |
| No-evidence claims | Response makes document-specific claims with no evidence | `would_qualify` | `qualify` |
| Pass 2 new claims | KB refinement introduced new hard constraints (entities, dates, amounts) not in Pass 1 or evidence | `would_qualify` | `qualify` |
| Stale cache | Exact cache hit missing guard metadata (handled in CacheInterceptor) | `would_revalidate_cache` | `revalidate_cache` |
| Evidence present | Evidence exists, scope matches, no new claims | `pass` | `pass` |

**Key design decisions:**
- **Mode-aware tool failure:** Optional auto-selected tool failures do NOT fail grounding unless zero usable evidence remains. Only required/active tools in `document_grounded` mode trigger hard failure.
- **Scope verification from metadata only:** Uses MCP tool result fields (`project_scoped`, `project_id`, `document_scoped`, `document_id`) — no separate DB lookup.
- **Cross-session memory is NOT evidence:** Memory provides conversational continuity, not factual authority. Document chunks outrank memory for grounding decisions.
- **Pass 2 invariant:** KB refinement may reformat, structure, compress, or clarify Pass 1. It may NOT introduce new factual claims not present in Pass 1 or evidence.

**Guard Result in `context_strategy.actual`:**
```json
{
  "grounding_mode": "document_grounded",
  "grounding_passed": true,
  "grounding_action": "pass",
  "grounding_reason": "document_grounded_evidence_present",
  "guard_schema_version": "grounding_guard.v1"
}
```

The public response intentionally exposes only the response-safe top-level guard fields above. The full `GroundingGuardResult` (including `failed_checks` and `observed_checks`) is retained internally on the response bundle / MCP context for cache writes and eval events.

**Observation vs Enforcement:**

| Mode | Response Text | Metadata | Config |
|---|---|---|---|
| `observation` (default) | Never modified | `grounding_passed`, `grounding_action` recorded | `grounding_guard.mode: observation` |
| `enforcement` (future) | May be qualified or refused | Same metadata | `grounding_guard.mode: enforcement` |

**Exact Cache Hit Handling** (in CacheInterceptor, not the full guard):
- Cached response WITH guard metadata → reuse stored result
- Cached response WITHOUT guard metadata (pre-guard entry) → mark `would_revalidate_cache`, `grounding_passed=false`
- Cache write path includes guard result so future hits can reuse it
- `cache_hit_served` hook payload includes cached tool evidence, `tool_result_count`, and the full/synthesized guard result
- Observation mode still serves the cached response regardless

**Fail-open behavior:** If the guard itself errors, the response goes through unchanged with a `GROUNDING_GUARD_ERROR` execution warning. The guard must never crash the request.

**Latency budget:** <50ms for all deterministic checks. No network IO, no LLM call. String matching and set operations on already-available data.

**Evaluation Event Writer** (async, in Phase 3 via PostTurnHookProtocol):
- First real `PostTurnHookProtocol` implementation
- Emits versioned `eval.v1` events with guard result, request scope, evidence counts, tools, answer text, cache tier
- Full-pipeline `turn_completed` hook payloads include serialized `ToolMessage` evidence and the full `GroundingGuardResult`, so eval metrics do not have to reconstruct evidence from public `context_strategy.actual`
- Handles both `turn_completed` and `cache_hit_served` events
- Writes to internal eval store (MongoDB `eval_events` collection)
- Fail-open: errors logged, never propagated

**Golden Eval Suite** (fixture-based, no live retrieval):
- Starts with 12-15 cases, grows to 30-50
- Two headline metrics: hallucination escape rate, false refusal rate
- Covers: zero evidence, scope mismatch, Pass 2 new claims, training-data override, cross-session conflict, false refusal calibration, stale cache

**Config:**
```yaml
grounding_guard:
  enabled: true
  mode: observation        # observation | enforcement
  fail_open: true
  max_evidence_chars: 20000
  max_response_chars_for_checks: 12000
```

**Launch gates before enforcement:**
- Hallucination escape rate below agreed threshold on golden suite
- False refusal rate below agreed threshold on evidence-present cases
- Production shadow-mode review across real sampled turns
- Pre-guard cache entries expired or marked `would_revalidate_cache`

**Data read:** Final response text, Pass 1 response text (when KB refinement ran), tool result messages, context_strategy trace, request filters/scope.
**Data produced:** Response-safe guard fields written to `context_strategy.actual`; full `GroundingGuardResult` carried internally for cache/eval; eval events emitted async via PostTurnHookProtocol.
**Data NOT read:** MongoDB, Redis, MCP Server, Business Service — the guard uses only data already available in the service at guard time.

**Evidence:** `grounding/default_guard.py`, `grounding/mode_deriver.py`, `grounding/evidence_extractor.py`, `grounding/constraints.py`, `grounding/models.py`, `grounding/protocols.py`, `grounding/evaluation/event_writer.py`, `pipeline/steps/answer_grounding.py`, `pipeline/executors/grounding/grounding_guard_executor.py`, `pipeline/recipes/conversational_query/recipe.py`, `cache/interceptor.py`.

---

### Step 12: Phase 3 — Post-LLM Async Persistence + Hooks

**Files:**
- `context_engine/pipeline/executors/post_llm/default_post_llm_executor.py` — dispatch, backpressure, KB usage, post-turn hooks
- `context_engine/pipeline/executors/post_llm/hooks.py` — hook payload serialization and bounded dispatch
- `context_engine/pipeline/executors/post_llm/kb_usage.py` — KB entry-id and token-usage helpers
- `context_engine/memory/persistence/persistence_coordinator.py` — PostLLM write orchestration
- `context_engine/memory/persistence/session_writer.py` — session persistence, summary maintenance, compression/rollup
- `context_engine/memory/persistence/session_checkpoint_writer.py` — Mongo session checkpoint writes/retries
- `context_engine/memory/persistence/message_conversion.py` / `turn_metadata.py` — conversion and response-safe turn metadata
- `context_engine/memory/session_memory/redis_session_memory_store.py` — atomic-ish Redis writes + message metadata persistence
- `context_engine/memory/session_memory/langchain_history_adapter.py` — `ce_meta` round-trip between CE messages and LangChain messages
- `context_engine/adapters/business_service/knowledge_base_client.py` — internal CE -> Business Service KB usage tracker
- `context_engine/grounding/evaluation/event_writer.py` — current post-turn eval hook

**Config:** `memory.rollup_every_n_turns`, `memory.keep_last_messages`, `memory.compression_enabled`, `memory.max_summary_tokens`, `memory.summary_update_every_n_turns`, `memory.mongo_persist_every_n_turns`, `memory.mongo_keep_messages`, `llm.roles.summarization.*`, typed `post_llm` settings (`dispatch_mode`, `timeout_seconds`, `max_inflight_tasks`, `kb_usage_timeout_seconds`, `post_turn_hook_timeout_seconds`, persistence worker/timeouts/retries).

**Flow:**
1. `DefaultPostLLMExecutor.execute()` schedules `asyncio.create_task(_persist_turn_background(...))` and returns immediately to the user.
2. Before dispatch, Post-LLM applies **backpressure**:
   - if in-flight post-LLM tasks `< max_inflight_tasks`, mode=`full`
   - if the lane is saturated, mode=`essential` and a `persistence_backpressure` warning is logged
   - `dispatch_mode` is currently `inprocess`, but the boundary is intentionally isolated so SQS + DLQ can replace only this seam later
3. `_persist_turn_background()` calls `PersistenceCoordinator.persist_turn_async()` under a bounded request-owned timeout (`post_llm.timeout_seconds=50`).
4. `PersistenceCoordinator` uses a **dedicated `ThreadPoolExecutor(max_workers=8)`**, not the shared default pool:
   - **Session commit first:** append the user turn and AI turn directly to Redis session storage, with turn metadata already attached to the AI message
   - **Fresh reload:** reload the saved context from Redis so compression/summary work operates on the true persisted state
   - **Metadata durability:** Redis message serialization stores `role`, `content`, and `meta`; the LangChain adapter round-trips that metadata through `additional_kwargs.ce_meta`
5. Summary/compression maintenance happens only after the turn is durably committed:
   - `llm.roles.summarization` (default `gpt-4o-mini`) owns rolling summaries and compression summaries
   - compression triggers when the token budget exceeds 85% or turn count reaches 12
   - after compression/rollup, CE keeps the last 12 raw messages and a bounded rolling summary (max 2400 tokens)
   - in `essential` mode, expensive summary/compression work is skipped so the lane cannot pile up under burst load
6. Mongo session-checkpoint persistence is **best-effort but retried**:
   - every 3 turns, full mode only
   - writes rolling summary + last 16 raw messages to MongoDB `session_memory_checkpoints`
   - retries 2 times with 1s backoff before downgrading the persistence result to partial
7. After persistence, CE tracks KB usage through the narrow Business Service KB adapter when the resolved KB context has entry IDs:
   - `BusinessServiceKnowledgeBaseClient.track_kb_usage()`
   - calls `POST /v1/business/{business_id}/knowledge-base/track-usage`
   - internal service key required
   - bounded by `post_llm.kb_usage_timeout_seconds`
   - failure is recorded in `persistence_outcome`, never propagated to the user path
8. Post-turn hooks run after persistence / KB usage work using the shared `post_turn_hooks` provider:
   - current hook: `EvalEventWriter`
   - full turns emit `turn_completed`
   - exact cache hits emit `cache_hit_served` from CacheInterceptor without running the full Post-LLM phase
   - hook payloads include response text, request scope, cache tier, serialized tool evidence, tool result count, and the full/synthesized grounding guard result
   - hooks are fail-open and bounded by `post_llm.post_turn_hook_timeout_seconds`
9. CE emits a structured `persistence_outcome` log event with:
   - `status`: `success` / `partial` / `failed`
   - `persistence_mode`: `full` / `essential` / `hooks_only`
   - `session_persisted`, `compression_applied`, `summary_updated`, `mongo_written`, `kb_usage_tracked`
   - `post_turn_hooks_succeeded`, `post_turn_hooks_failed`
   - timing metadata for Redis/session/Mongo work

**Data persisted:** Redis session memory with per-message metadata, rolling summary in Redis meta, MongoDB `session_memory_checkpoints` checkpoints, Business Service KB usage increments, internal MongoDB `eval_events` when the eval writer is enabled.
**Data discarded:** Nothing on the user path — post-LLM work is additive and degrade-open.

**Current live note:** Step 12 does not emit Business Service `turn_signals` in the live CE code. KB usage tracking and eval events are the active post-turn side effects.

**On failure:** Logged but never propagated. The user already has their response. Partial failures are surfaced in `persistence_outcome`, not in the synchronous CE response.

**Evidence:** `pipeline/executors/post_llm/default_post_llm_executor.py`, `pipeline/executors/post_llm/hooks.py`, `pipeline/executors/post_llm/kb_usage.py`, `memory/persistence/persistence_coordinator.py`, `memory/persistence/session_writer.py`, `memory/persistence/session_checkpoint_writer.py`, `memory/session_memory/redis_session_memory_store.py`, `memory/session_memory/langchain_history_adapter.py`, `adapters/business_service/knowledge_base_client.py`, `grounding/evaluation/event_writer.py`.

---

### Step 13: Response Construction and Return

**Files:**
- `context_engine/pipeline/steps/public_response.py` — public response construction step
- `context_engine/pipeline/response_builder.py` — response/source/context-strategy helpers
- `context_engine/pipeline/processor.py + context_engine/pipeline/recipes/conversational_query/recipe.py` — route processor and response bundle return
- `context_engine/models/mcp_response.py` — typed Step 13 models (`CEResponseData`, `InternalResponseBundle`, `CacheMetadata`, `TokenUsageSummary`, `SourceRef`)
- `context_engine/models/context_strategy.py` — `ContextStrategyTrace`
- `context_engine/cache/interceptor.py` — exact-hit parity + nested cache metadata injection
- `context_engine/api/routers/query.py` — `ContextEngineQueryResponse` wrapping
- `om-insights-business-service/api/v1/user/query_routes.py` — proxy preserves CE JSON error bodies + `X-Trace-ID`

**Step 13 now has two layers:**

1. **InternalResponseBundle** (never leaves CE)
   - `public: CEResponseData`
   - `tool_messages: List[ToolMessage]` for dedup cache writes
   - `grounding_guard_result: Optional[Dict]` for exact/session cache writes and eval hooks

2. **CEResponseData** (public contract, always serialized)
```json
{
  "schema_version": "ce_response.v1",
  "request_id": "req_...",
  "trace_id": "trace_...",
  "response": "The contract contains...",
  "response_mode": "auto",
  "structured_data": null,
  "result_kind": "single_turn",
  "tools_used": ["document_search", "contract_analyzer"],
  "sources": [
    {
      "kind": "document",
      "source_id": "doc_123",
      "label": "contract.pdf",
      "tool": "document_search",
      "locator": "page:4",
      "relevance": 0.91
    }
  ],
  "token_usage": {
    "pass1_input": 4200,
    "pass1_output": 800,
    "pass2_input": 300,
    "pass2_output": 450,
    "total": 5750
  },
  "context_strategy": { "schema_version": "context_strategy.v1", "recipe_name": "conversational_query", "query_type": "factual", "...": "..." },
  "execution_warnings": [],
  "cache": {
    "hit": false,
    "tier": null,
    "check_time_ms": 12.0,
    "service_time_ms": 3450.0
  },
  "debug_logs": []
}
```

**What the public response step does now:**
- Builds the public `CEResponseData` via `build_public_response(...)`
- Extracts `tools_used` from tool messages / preferred tool summary
- Extracts generic `sources` from tool payloads without leaking raw chunks
- Surfaces synchronous `token_usage` as `pass1/pass2/total`
- Keeps tool messages off the public payload by returning them only inside `InternalResponseBundle`

**ContextStrategyTrace** (attached to every response, all paths):
```json
{
  "schema_version": "context_strategy.v1",
  "recipe_name": "conversational_query",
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
    "tool_results_truncated": false,
    "cache_hit": false,
    "cache_tier": null,
    "tools_skipped": false,
    "tool_calls_count": 2,
    "tool_result_count": 2,
    "llm_tier": "standard",
    "llm_model_label": "gpt-4.1",
    "llm_timeout_seconds": 45,
    "grounding_mode": "document_grounded",
    "grounding_passed": true,
    "grounding_action": "pass",
    "grounding_reason": "document_grounded_evidence_present",
    "guard_schema_version": "grounding_guard.v1"
  },
  "reasons": ["document_scoped", "query_type:factual"],
  "active_focus": null
}
```

For cache hit paths, a minimal trace is built with `cache_hit: true`, `cache_tier`, and `tools_skipped: true`. Exact cache hits also carry stored guard fields, or synthesize `would_revalidate_cache` when a pre-guard cache entry lacks metadata. Session-semantic hits run the LLM and Step 11.5 again, so their trace records the new guard decision for the newly generated response.

**CacheInterceptor behavior now:**
- Exact cache hit returns a full `CEResponseData` shape, not a reduced dict
- Full/semantic paths attach nested `CacheMetadata` to `bundle.public.cache`
- Dedup cache writes read `bundle.tool_messages`; no `_internal_tool_results` field is sent through the public response

**Final HTTP response to UI:**
```json
{
  "success": true,
  "data": {
    "schema_version": "ce_response.v1",
    "request_id": "req_...",
    "trace_id": "trace_...",
    "response": "The contract contains...",
    "response_mode": "auto",
    "result_kind": "single_turn",
    "tools_used": ["document_search"],
    "sources": [],
    "token_usage": {
      "pass1_input": 4200,
      "pass1_output": 800,
      "pass2_input": 0,
      "pass2_output": 0,
      "total": 5000
    },
    "context_strategy": { "schema_version": "context_strategy.v1", "recipe_name": "conversational_query", "query_type": "factual", ... },
    "debug_logs": [],
    "execution_warnings": [],
    "cache": {
      "hit": false,
      "tier": null,
      "check_time_ms": 12.0,
      "service_time_ms": 3450.0
    }
  }
}
```

**Proxy note:** When CE returns a non-200 JSON error body, Business Service now forwards that body and `X-Trace-ID` instead of collapsing everything into a generic `CE_ERROR`. This preserves `trace_id` and `error_context.stage/component` at the browser boundary.

**Evidence:** `pipeline/steps/public_response.py`, `pipeline/response_builder.py`, `pipeline/processor.py`, `pipeline/recipes/conversational_query/recipe.py`, `mcp_response.py`, `context_strategy.py`, `cache/interceptor.py`, CE `query.py`, BS `query_routes.py`.

---

### Step 14: UI Response Handling

**Files:**
- `src/app/core/services/query.service.ts`
- `src/app/shared/components/data-display/query-interface/query-interface.component.ts`
- `src/app/core/services/session.service.ts`
- `src/app/features/owner/owner-chat/owner-chat.component.ts`
- `src/app/shared/components/modals/document-chat-modal/document-chat-modal.component.ts`

**Flow:**
1. Business Service returns CE's typed response body unchanged on success and forwards CE's structured JSON errors plus `X-Trace-ID` on non-200 JSON failures.
2. `QueryService.executeQuery()` sends browser queries through the Business Service proxy, disables automatic POST retries, and records in-memory recent-query history.
3. `QueryService.normalizeResponse()` converts the public Step 13 envelope into one UI-safe shape: `response`, `toolsUsed`, `selectedTools`, `sources`, `tokenUsage`, `cache`, `contextStrategy`, `executionWarnings`, `structuredData`, `requestId`, `traceId`.
4. `QueryService.normalizeError()` normalizes FastAPI proxy errors, Lambda proxy errors, CE structured errors, and generic browser/network exceptions into one consistent UI error object.
5. `QueryInterfaceComponent` renders the normalized answer, all `toolsUsed`, and up to four `sources`.
6. `OwnerChatComponent` stores the full normalized assistant metadata in `SessionService` so Ask AI sessions preserve `toolsUsed`, `sources`, `tokenUsage`, `responseMode`, `structuredData`, `contextStrategy`, `cache`, `executionWarnings`, `requestId`, and `traceId`.
7. `DocumentChatModal` uses the same normalization layer for success/error handling and now persists the same richer assistant metadata contract as Ask AI sessions.

**Data actively consumed in UI now:** `response`, `tools_used`, `sources`, forwarded CE error messages, and trace-aware normalized errors.
**Data preserved in persisted chat sessions for future UI surfaces:** `token_usage`, `context_strategy`, `cache`, `execution_warnings`, `structured_data`, `request_id`, `trace_id`.
**Current UI gaps:** `execution_warnings`, `cache`, `token_usage`, and `context_strategy` are preserved but not yet rendered in a debug/inspector surface.

**Evidence:** `query.service.ts`, `session.service.ts`, `query-interface.component.ts`, `owner-chat.component.ts`, `document-chat-modal.component.ts`, Business Service `query_routes.py`, Business Service `session_routes.py`.

---

## 2. Current Runtime Flow Diagram

```mermaid
flowchart TD
  %% ═══════════════════════════════════════════════════════════════
  %% USER → BUSINESS SERVICE → CONTEXT ENGINE ENTRY
  %% ═══════════════════════════════════════════════════════════════
  U["👤 User types query in Ask AI"] --> UI["Angular QueryService builds request<br/>session_id, business_id, domain, tier,<br/>filters, active_tools, KB IDs, response_mode"]
  UI --> BS["Business Service POST /v1/query<br/>✅ validates JWT<br/>✅ injects business_id + user_id<br/>✅ signs CE request with server-side API key"]
  BS --> CEAuth["Context Engine POST /v1/context-engine<br/>✅ X-API-Key auth<br/>⛔ CE_API_KEY required outside local/dev/test<br/>⛔ Startup fails if missing in AWS"]

  %% ═══════════════════════════════════════════════════════════════
  %% PHASE 0: CACHE CHECK (can short-circuit entire pipeline)
  %% ═══════════════════════════════════════════════════════════════
  CEAuth --> CacheScope["🔑 Phase 0: CacheInterceptor<br/>Build CacheScope = business + session +<br/>RequestExecutionSignature(filters, tools, tier, KB, mode)"]
  CacheScope --> ExactHit{"⚡ Exact cache hit?<br/>(same query + same scope + 3min TTL)"}

  ExactHit -- "✅ HIT" --> GuardMeta{"Guard metadata<br/>in cached response?"}
  GuardMeta -- "yes" --> ExactResponse["Return cached response<br/>reuse stored GroundingGuardResult"]
  GuardMeta -- "no (pre-guard entry)" --> ExactStale["Synthesize:<br/>grounding_passed=false<br/>action=would_revalidate_cache<br/>reason=cache_entry_missing_guard_metadata"]
  ExactStale --> ExactResponse
  ExactResponse --> CacheHitHook["🪝 Emit cache_hit_served hook<br/>EvalEventWriter records eval.v1 event"]
  CacheHitHook --> BSReturn["Business Service forwards response unchanged"]
  BSReturn --> UIDisplay["🖥️ UI normalizes + displays<br/>response, toolsUsed, sources, contextStrategy,<br/>cache, warnings, traceId"]

  ExactHit -- "❌ MISS" --> SemanticHit{"🧠 Semantic cache hit?<br/>(similar query + context embedding > 0.70)"}
  SemanticHit -- "✅ HIT" --> SemanticPath["Attach session_cache_payload to request<br/>Skip Phase 1 (no tool execution)<br/>Build lightweight prompt from cached evidence"]
  SemanticPath --> LLM

  %% ═══════════════════════════════════════════════════════════════
  %% PHASE 1: PRE-LLM (context loading, tools, prompt assembly)
  %% ═══════════════════════════════════════════════════════════════
  SemanticHit -- "❌ MISS" --> PreLLM["📋 Phase 1: Pre-LLM"]
  PreLLM --> Needs["Step 5.0: ContextNeedsDetector (deterministic, <1ms)<br/>→ query_type (factual/analytical/comparative/generative/follow_up)<br/>→ is_document_scoped?<br/>→ needs_cross_session?<br/>→ candidate_kb_needed?<br/>→ budget allocation (evidence/history/KB %)"]

  Needs --> Load["Step 5a-5c: Parallel Loading (asyncio.gather, 2s timeout)<br/>✅ Session memory from Redis (always)<br/>⚡ Cross-session memory from MongoDB session checkpoints (only if needed)<br/>⚡ KB entries from Business Service /resolve (only if selected/detected)"]

  Load --> Focus["Step 5e: ActiveFocusResolver<br/>Derive working-memory focus from:<br/>filters → filenames → recent tool results → summary<br/>Output: document/multi-document focus with confidence"]

  Focus --> Refiner{"Step 5d: LLM refinement needed?<br/>(follow_up OR comparative OR<br/>generative+KB)"}
  Refiner -- "yes (ambiguous query)" --> RefinedPlan["Fast LLM refines effective_query<br/>Uses active_focus anchors<br/>Safety: entity drift check, confidence ≥ 0.6,<br/>length ≤ 600 chars, original always preserved"]
  Refiner -- "no (clear query)" --> Assemble
  RefinedPlan --> Assemble["Step 7: MCPContext Assembly<br/>history + summary + KB context + policy +<br/>response_mode + active_focus + query_rewrite"]

  %% ═══════════════════════════════════════════════════════════════
  %% STEP 8: MCP TOOL EXECUTION (the intelligence bridge)
  %% ═══════════════════════════════════════════════════════════════
  Assemble --> Discover["Step 8a: Tool Discovery via MCP /mcp<br/>Streamable HTTP; CE-side cache (5min TTL)<br/>Returns tools filtered by domain + tier"]

  Discover --> PolicyFilter{"Policy filter?<br/>allowed_tools / blocked_tools"}
  PolicyFilter --> Select["Step 8b-8d: Tool Selection<br/>Path 1: active_tools → direct (skip LLM)<br/>Path 2: LLM selector with strategy hints<br/>Then: dedupe + cap (max 3) + inject filters"]

  Select --> EvidencePlan["Step 8e: CE Evidence Planning<br/>required deterministic; optional LLM only when scoped<br/>validate provider, scope, budget, sufficiency"]
  EvidencePlan --> InsertProvider["Apply EvidencePlan<br/>insert provider nodes, dedupe consumers,<br/>record min_items/on_insufficient"]
  InsertProvider --> Execute["Step 8f: Execute tools via MCP<br/>Deadline-aware (20s total budget)<br/>Layer 1 tool cache: semantic for search, exact for others"]

  Execute --> MCP["MCP Server tool_gateway<br/>✅ tier/domain access control<br/>⛔ local LLM blocked outside dev/test<br/>Route: native handler OR template LLM"]
  MCP --> ToolMessages["ToolMessage results with metadata<br/>(project_scoped, document_id, scores, content)"]

  ToolMessages --> Recovery{"All results empty<br/>AND no active_tools?"}
  Recovery -- "yes" --> RetrievalRecovery["Retrieval recovery (if budget remains)<br/>1. Try retrieval tool with original query<br/>2. Generate 3 alt queries via fast LLM<br/>3. Try each in parallel<br/>4. Use first non-empty result"]
  Recovery -- "no" --> Prompt
  RetrievalRecovery --> Prompt

  %% ═══════════════════════════════════════════════════════════════
  %% STEP 9: PROMPT ASSEMBLY
  %% ═══════════════════════════════════════════════════════════════
  Prompt --> PromptBuild["Step 9: Prompt Assembly<br/>SmartContextManager allocates 48K token budget:<br/>• Stable prefix (identity, persona, KB, rules) → provider cache<br/>• Variable context (summary, resources, tool frame)<br/>• Chat history (plan-driven window)<br/>• User query + evidence brief suffix<br/>• AIMessage + ToolMessages (OpenAI adjacency contract)"]

  %% ═══════════════════════════════════════════════════════════════
  %% PHASE 2: LLM INVOCATION
  %% ═══════════════════════════════════════════════════════════════
  PromptBuild --> LLM["⚡ Step 10: LLM Invocation<br/>ModelSelector routes by ExecutionPolicy.llm_tier:<br/>fast (25s) / standard (45s) / strong (60s)<br/>Records tier + model + timeout in context_strategy.actual"]

  %% ═══════════════════════════════════════════════════════════════
  %% PHASE 2.5: KB REFINEMENT (conditional)
  %% ═══════════════════════════════════════════════════════════════
  LLM --> KBRefine{"Step 11: KB refinement needed?<br/>(templates/exemplars selected<br/>AND response ≥ 300 chars<br/>AND text-like mode)"}
  KBRefine -- "yes" --> Pass2["Pass 2: Constrained KB Refinement<br/>• Template/checklist/exemplar compiler<br/>• Bounded evidence from Pass 1<br/>• Structured JSON output required<br/>• Fact-preservation validation (confidence ≥ 0.85)<br/>• Named entity + amount + date checks<br/>• Fail-open: returns Pass 1 on any degradation"]
  KBRefine -- "no" --> Guard
  Pass2 --> Guard

  %% ═══════════════════════════════════════════════════════════════
  %% STEP 11.5: ANSWER GROUNDING GUARD (the truth contract)
  %% ═══════════════════════════════════════════════════════════════
  Guard["🛡️ Step 11.5: Answer Grounding Guard<br/>OBSERVATION MODE (never modifies response)<br/>1. Derive GroundingMode from signals<br/>2. Extract evidence snapshot from tools<br/>3. Run deterministic checks (<15ms)<br/>4. Write result to context_strategy.actual<br/>5. Full GroundingGuardResult stored for eval + cache"]

  Guard --> GuardDecision{"Guard decision?"}
  GuardDecision -- "pass" --> PublicResponse
  GuardDecision -- "would_qualify<br/>(scope mismatch, no-evidence claims,<br/>Pass 2 new claims)" --> PublicResponse
  GuardDecision -- "would_refuse<br/>(zero evidence in document_grounded,<br/>required tool failed)" --> PublicResponse

  %% ═══════════════════════════════════════════════════════════════
  %% RESPONSE + ASYNC WORK
  %% ═══════════════════════════════════════════════════════════════
  PublicResponse["Step 13: Build Response Envelope<br/>CEResponseData (ce_response.v1):<br/>response, tools_used, sources, token_usage,<br/>context_strategy (with grounding fields),<br/>cache metadata, execution_warnings"]

  PublicResponse --> CacheWrite["🔄 Async: Cache write-behind<br/>Stores response + scored tool_results +<br/>context_strategy + full GroundingGuardResult"]
  PublicResponse --> PostLLM["🔄 Async: Phase 3 Post-LLM<br/>(fire-and-forget, bounded lane, backpressure)"]
  PostLLM --> Persist["Redis session commit + summary<br/>Mongo checkpoint (every 3 turns, retries)"]
  PostLLM --> KBUsage["Business Service KB usage tracking<br/>/knowledge-base/track-usage"]
  PostLLM --> EvalHooks["🪝 PostTurnHookProtocol<br/>EvalEventWriter → eval.v1 event to Mongo<br/>(includes full guard result + tool evidence)"]
  PublicResponse --> BSReturn
```

---

## 3. Config-Impact Section

Every config key that affects the live query pipeline, where it's read, and what it controls.

### Context Engine Config (`context_engine/config/context_engine_config.yaml`)

| Config Key | Default | Read By | Impact |
|---|---|---|---|
| `llm.model` | `"gpt-4.1"` | `CoreInfraContainer` | Primary LLM model for Pass 1 synthesis |
| `llm.temperature` | `0.1` | `CoreInfraContainer` | Response creativity/determinism |
| `llm.timeout_seconds` | `45` | `DefaultLLMExecutor` | Max wait for Pass 1 LLM response |
| `llm.tier_timeouts.fast` | `25` | `DefaultModelSelector` | Timeout when `ExecutionPolicy.llm_tier=fast` |
| `llm.tier_timeouts.standard` | `45` | `DefaultModelSelector` | Timeout for default/standard synthesis tier |
| `llm.tier_timeouts.strong` | `60` | `DefaultModelSelector` | Timeout when `ExecutionPolicy.llm_tier=strong` |
| `llm.provider` | `"openai"` | `CoreInfraContainer` | OpenAI vs Bedrock routing |
| `llm.roles.fast.model` | `"gpt-4o"` | `CoreInfraContainer` | Model for tool selection, context plan refinement, retrieval recovery |
| `llm.roles.fast.temperature` | `0.0` | `CoreInfraContainer` | Deterministic for selection tasks |
| `llm.roles.strong.model` | `"gpt-4.1"` | `CoreInfraContainer`, `DefaultModelSelector` | Optional premium synthesis tier; falls back to default role when not separately configured |
| `llm.roles.refinement.model` | `"gpt-4o-mini"` | `CoreInfraContainer` | Dedicated Pass 2 refinement/formatting model |
| `llm.roles.refinement.temperature` | `0.0` | `CoreInfraContainer` | Deterministic structured refinement |
| `llm.roles.summarization.model` | `"gpt-4o-mini"` | `CoreInfraContainer`, `PersistenceCoordinator` | Dedicated Step 12 summary/compression model |
| `llm.roles.summarization.temperature` | `0.0` | `CoreInfraContainer`, `PersistenceCoordinator` | Deterministic summary maintenance |
| `session_memory.ttl_seconds` | `259200` (72h) | `ContextLoader` | Redis session expiry |
| `session_memory.max_messages` | `50` | `ContextLoader` | Max messages in Redis session |
| `memory.max_token_limit` | `4800` | `ContextLoader`, `PersistenceCoordinator` | LangChain buffer memory token cap |
| `memory.rollup_every_n_turns` | `12` | `PersistenceCoordinator` | When to compress history |
| `memory.keep_last_messages` | `12` | `PersistenceCoordinator` | Raw messages kept after rollup |
| `memory.compression_enabled` | `true` | `PersistenceCoordinator` | Enable/disable intelligent compression |
| `memory.compression_threshold` | `0.85` | `PersistenceCoordinator` | Token budget % to trigger compression |
| `memory.max_summary_tokens` | `2400` | `PersistenceCoordinator` | Hard cap on rolling summary |
| `memory.summary_update_every_n_turns` | `1` | `PersistenceCoordinator` | Summary update frequency |
| `memory.mongo_persist_every_n_turns` | `3` | `PersistenceCoordinator` | MongoDB write frequency |
| `memory.mongo_keep_messages` | `16` | `PersistenceCoordinator` | Raw messages saved to MongoDB |
| `memory.track_kb_in_summary` | `true` | `PersistenceCoordinator` | Track KB entries in summary metadata |
| `kb.enabled` | `true` | `ParallelContextLoader` | Master switch for KB loading |
| `kb.business_service_url` | `"http://localhost:8005"` | `BusinessServiceKnowledgeBaseClient` | Business Service URL for /resolve |
| `kb.resolve_timeout` | `2.0` | `BusinessServiceKnowledgeBaseClient` | HTTP timeout per attempt |
| `kb.default_token_budget` | `2000` | `BusinessServiceKnowledgeBaseClient` | Max tokens for user-selected KB context |
| `kb.max_entries_per_request` | `8` | `BusinessServiceKnowledgeBaseClient` | Max KB entries per query |
| `kb.auto_apply_token_budget` | `900` | `BusinessServiceKnowledgeBaseClient` | Token budget for detector-triggered ambient KB |
| `kb.auto_apply_max_entries` | `3` | `BusinessServiceKnowledgeBaseClient` | Max auto-apply ambient entries |
| `kb_refinement.timeout_seconds` | `30` | `DefaultKBRefinementExecutor` | Max wait for Pass 2 refinement |
| `kb_refinement.min_response_chars` | `300` | `DefaultKBRefinementExecutor` | Minimum Pass 1 response length before refinement |
| `kb_refinement.template_max_tokens` | `6000` | `DefaultKBRefinementExecutor` | Hard cap for template/checklist/exemplar block |
| `kb_refinement.evidence_max_tokens` | `2000` | `DefaultKBRefinementExecutor` | Hard cap for evidence carried into Pass 2 |
| `kb_refinement.max_templates` | `1` | `DefaultKBRefinementExecutor` | Max templates selected for Pass 2 |
| `kb_refinement.max_exemplars` | `2` | `DefaultKBRefinementExecutor` | Max exemplars selected for Pass 2 |
| `kb_refinement.max_checklists` | `1` | `DefaultKBRefinementExecutor` | Max checklists selected for Pass 2 |
| `grounding_guard.enabled` | `true` | `ContextEngineContainer` | Wires or skips Step 11.5 guard and eval writer |
| `grounding_guard.mode` | `"observation"` | `DefaultAnswerGroundingGuard` | Observation records guard metadata without modifying responses; enforcement is future-gated |
| `grounding_guard.fail_open` | `true` | `DefaultAnswerGroundingGuard`, `AnswerGroundingStep` | Guard errors produce warnings and never crash the request |
| `grounding_guard.max_evidence_chars` | `20000` | `GroundingEvidenceExtractor` | Evidence text cap for deterministic guard checks |
| `grounding_guard.max_response_chars_for_checks` | `12000` | `DefaultAnswerGroundingGuard` | Response text cap for deterministic guard checks |
| `mcp.servers.default.url` | `"http://127.0.0.1:8001/mcp"` | `MultiServerTransport` | MCP Server endpoint (Streamable HTTP) |
| `mcp.servers.default.transport` | `"http"` | `MultiServerTransport` | Production transport protocol (`http` maps to Streamable HTTP) |
| `mcp.timeout` | `20` | `MCPServerToolStageAdapter` | Legacy cap retained for compatibility with existing config readers |
| `mcp.request_deadline_seconds` | `20` | `MCPServerToolStageAdapter` | Overall Step 8 budget under the live Business Service proxy path; intentionally leaves headroom inside the 55s BS proxy SLA for Pass 1 synthesis and optional Pass 2 refinement |
| `mcp.tool_discovery.timeout_seconds` | `3` | `MCPServerToolStageAdapter` | Tool discovery timeout |
| `mcp.tool_discovery.cache_ttl_seconds` | `300` | `MCPToolLoader` | CE-side tool definition cache TTL |
| `mcp.tool_selection.timeout_seconds` | `8` | `MCPServerToolStageAdapter` | Tool selection LLM timeout |
| `mcp.tool_selection.max_history_messages` | `8` | `LLMToolSelector` | Conversation context for tool selection |
| `mcp.tool_execution.timeout_seconds` | `18` | `MCPServerToolStageAdapter` | Per-tool execution timeout |
| `mcp.retrieval_recovery.generation_timeout_seconds` | `2` | `RetrievalRecovery` | Alternative query generation timeout |
| `mcp.retrieval_recovery.min_budget_seconds` | `5` | `RetrievalRecovery` | Min remaining budget to attempt recovery |
| `mcp.auto_materialization.enabled` | `true` | `MCPServerToolStageAdapter` | Auto-insert missing provider tools |
| `mcp.auto_materialization.max_insertions` | `1` | `MCPServerToolStageAdapter` | Max auto-inserted tools per request |
| `mcp.auto_materialization.allowed_side_effects` | `["none", "read"]` | `MCPServerToolStageAdapter` | Only auto-insert tools with these declared side effects; missing side-effect metadata is unsafe |
| `mcp.postprocessing.aoss_threshold` | `80.0` | `ToolResultProcessor` | Min relevance score for chunks |
| `post_llm.dispatch_mode` | `"inprocess"` | `DefaultPostLLMExecutor` | Current Step 12 dispatch seam; future queue-backed worker replaces this boundary |
| `post_llm.timeout_seconds` | `50` | `DefaultPostLLMExecutor` | Request-owned bookkeeping timeout for background post-LLM work |
| `post_llm.max_inflight_tasks` | `24` | `DefaultPostLLMExecutor` | Backpressure threshold before Step 12 downgrades to `essential` mode |
| `post_llm.kb_usage_timeout_seconds` | `8.0` | `DefaultPostLLMExecutor` | Timeout for CE -> Business Service KB usage tracking |
| `post_llm.post_turn_hook_timeout_seconds` | `5.0` | `DefaultPostLLMExecutor`, `CacheInterceptor` | Per-hook timeout for `turn_completed` and `cache_hit_served` PostTurnHookProtocol handlers |
| `post_llm.persistence.max_workers` | `8` | `PersistenceCoordinator` | Dedicated executor width for background persistence |
| `post_llm.persistence.session_timeout_seconds` | `40` | `PersistenceCoordinator` | Timeout for session-memory commit + summary maintenance |
| `post_llm.persistence.session_checkpoint_timeout_seconds` | `5` | `PersistenceCoordinator` | Timeout for MongoDB session-checkpoint write |
| `post_llm.persistence.mongo_retry_attempts` | `2` | `PersistenceCoordinator` | Retry count for Mongo checkpoint persistence |
| `post_llm.persistence.mongo_retry_backoff_seconds` | `1.0` | `PersistenceCoordinator` | Backoff between Mongo checkpoint retries |
| `context_plan_refinement.min_confidence` | `0.6` | `ContextPlanRefiner` | Threshold to accept effective query |
| `context_plan_refinement.timeout_seconds` | `2` | `ContextPlanRefiner` | Refinement LLM timeout |
| `context_plan_refinement.max_history_messages` | `4` | `ContextPlanRefiner` | Recent messages for refinement |
| `context_plan_refinement.max_effective_query_chars` | `600` | `ContextPlanRefiner` | Max accepted effective query length |
| `caching.semantic_cache.enabled` | `true` | `CacheInterceptor` | Master switch for Layer 2 dedup guard |
| `caching.semantic_cache.tier2_enabled` | `true` | `TieredCache` | Enables/disables response-level session semantic cache path |
| `caching.semantic_cache.ttl_seconds` | `180` | `ExactMatchCache` | Dedup guard TTL (3 min) |
| `caching.session_cache.enabled` | `true` | `TieredCache` | Tier 2 session semantic cache switch |
| `caching.session_cache.similarity_threshold` | `0.70` | `SessionSemanticCache` | Context-aware matching threshold |
| `caching.session_cache.ttl_seconds` | `3600` | `SessionSemanticCache` | Session cache TTL (1 hour) |
| `caching.session_cache.max_entries_per_scope` | `20` | `SessionSemanticCache` | Max cached turns per session |
| `caching.tool_cache.default_ttl` | `300` | `MCPToolCache` | Layer 1 tool result cache default TTL |
| `caching.tool_cache.similarity_threshold` | `0.85` | `MCPToolCache` | Semantic matching threshold for search tools |
| `context_needs.cross_session.enabled` | `true` | `DeterministicContextNeedsDetector` | Master switch for cross-session detection |
| `context_needs.kb_candidate_detection.enabled` | `true` | `DeterministicContextNeedsDetector` | KB candidate signal detection |
| `context_loading.cross_session.enabled` | `true` | `ParallelContextLoader` | Master switch for cross-session loading |
| `context_loading.cross_session.max_checkpoints` | `3` | `ParallelContextLoader` | Max session checkpoints used for cross-session memory |
| `context_plan_refinement.max_effective_query_chars` | `600` | `ContextPlanRefiner` | Max rewritten query length |
| `performance.max_context_tokens` | `48000` | `SmartContextManager` | Total token budget for LLM |
| `prompt.domain_overlays.enabled` | `false` | `PromptComposer`, `MessageBuilder` | Shared prompt path is neutral by default; domain overlays are opt-in |

### Business Service Config

| Config Key | Default | Read By | Impact |
|---|---|---|---|
| `context_engine_url` | `"http://localhost:8000"` | `query_routes.py` / Lambda query proxy | Base URL for Business Service -> Context Engine proxy |
| `context_engine_query_timeout_seconds` | `55.0` | `query_routes.py` / Lambda query proxy | Browser query ingress timeout on the Business Service proxy path |
| `context_engine_session_summary_timeout_seconds` | `10.0` | `query_routes.py` / Lambda query proxy | Session-summary proxy timeout |
| `internal_service_api_key` | `""` | `api/v1/internal/dependencies.py`, CE `BusinessServiceKnowledgeBaseClient` | Auth key for CE -> Business Service internal KB resolve/track routes |

### Validated Runtime Baseline (May 19, 2026)

| Service | Verified Runtime Baseline | Why It Matters |
|---|---|---|
| Context Engine | `langchain 1.2.15`, `langchain-core 1.3.2`, `langchain-openai 1.2.1`, `langchain-classic 1.0.4`, `langgraph 1.1.9`, `mcp 1.27.0`, `openai 2.32.0`, `fastapi 0.136.1`, `pydantic 2.13.3` | Step 8-13 behavior in this trace was validated against this live CE runtime, including the May 19 evidence-planning path. |
| Business Service | `fastapi 0.136.1`, `openai 2.32.0`, `pydantic 2.13.3`, `pymongo 4.17.0`, `mangum 0.21.0` | Proxy ingress and internal KB resolve/track routes are the CE-facing BS contracts in this trace. |
| MCP Server | `mcp 1.27.0`, `openai 2.32.0`, `pydantic 2.13.3`, `motor 3.7.1`, `pymongo 4.17.0`, `dependency-injector 4.49.0`, `uvicorn 0.46.0`, `aioboto3 15.5.0`, `boto3/botocore 1.40.61` | Streamable HTTP, seeded tool contracts, and executor imports were validated against this compatible MCP runtime. |

### Environment Variables (Override YAML)

| Env Var | Overrides | Used By |
|---|---|---|
| `ENVIRONMENT` | startup/runtime environment classification | CE `app.py`, CE/MCP local-provider guards |
| `CE_API_KEY` | — | `query.py` API key auth; required at startup outside local/dev/test |
| `INTERNAL_SERVICE_API_KEY` | `kb.internal_service_api_key` | CE → Business Service internal KB + turn-signal routes |
| `OPENAI_API_KEY` | `llm.api_key` | `CoreInfraContainer` |
| `LLM_PROVIDER` | `llm.provider` | `CoreInfraContainer` |
| `ALLOW_LOCAL_LLM_PROVIDER_FOR_TESTS` | explicit deployed-env test override | CE and MCP local deterministic LLM provider guards |
| `FAST_LLM_MODEL` | `llm.roles.fast.model` | `CoreInfraContainer` |
| `FAST_LLM_PROVIDER` | `llm.roles.fast.provider` | `CoreInfraContainer` |
| `STRONG_LLM_MODEL` | `llm.roles.strong.model` | `CoreInfraContainer` |
| `STRONG_LLM_PROVIDER` | `llm.roles.strong.provider` | `CoreInfraContainer` |
| `REFINEMENT_LLM_PROVIDER` | `llm.roles.refinement.provider` | `CoreInfraContainer` |
| `SUMMARIZATION_LLM_PROVIDER` | `llm.roles.summarization.provider` | `CoreInfraContainer` |
| `MONGODB_URI` | `mongo.uri` | `CoreInfraContainer` |
| `REDIS_HOST` / `REDIS_PORT` | `redis.host` / `redis.port` | `CoreInfraContainer` |
| `ELASTICACHE_ENDPOINT` | `elasticache.endpoint` | `CoreInfraContainer` |
| `BEDROCK_MODEL_ID` | `llm.bedrock_model_id` | `CoreInfraContainer` |
| `BEDROCK_REGION` | `llm.bedrock_region` | `CoreInfraContainer` |

### Angular Environment Config

| Key | Dev | Prod | Used By |
|---|---|---|---|
| `apiUrl` | `http://localhost:8005/v1` | API Gateway URL | `AuthService`, `BusinessService`, `QueryService` |

---

## 4. Current Runtime State Matrix

This section is intentionally a current-state matrix, not a historical bug ledger. Implemented items are documented in the step trace above; only behavior that still affects how engineers should understand the live pipeline appears here.

### Current Runtime Guarantees

| Area | Current Runtime State | Primary Evidence |
|---|---|---|
| Browser-to-CE security boundary | Browser calls Business Service only. Business Service validates JWT and signs the server-to-server CE call. CE API key is not shipped in Angular. | Step 2, Step 3 |
| CE startup auth guard | Empty `CE_API_KEY` is local/dev/test only. Non-local CE startup fails if the key is missing. | Step 3 |
| Local deterministic LLM guard | CE and MCP block local deterministic LLM providers outside local/dev/test unless `ALLOW_LOCAL_LLM_PROVIDER_FOR_TESTS=true`. | Step 3, Step 8, Step 10 |
| Response cache isolation | Exact and session-semantic response caches include `RequestExecutionSignature` so filters, project/document scope, active tools, KB selections, response mode, and correctness-affecting policy fields produce distinct cache scopes. | Step 4 |
| Semantic cache path | Tier 2 session semantic cache is enabled in config. Hits skip Phase 1 but still run LLM, Step 11.5 guard, Step 12 persistence, turn signals, and eval hooks. | Step 4 |
| Active focus | CE resolves request-local `active_focus` from filters, filenames, recent message metadata/content, or summary. It is stored in `mcp_context.memory` and `context_strategy.active_focus`. | Step 5e, Step 7 |
| Model routing | `ExecutionPolicy.llm_tier` routes synthesis to fast/standard/strong model selections with per-tier timeout metadata in `context_strategy.actual`. | Step 10 |
| Project-scoped retrieval | CE injects `project_id` filters into tool args. MCP `document_search` accepts `project_id`, resolves project document IDs, searches scoped chunks, and returns project scope metadata. | Step 8 |
| CE evidence planning | CE creates a response-safe `EvidencePlan` before MCP provider execution. Required evidence is deterministic; optional evidence is scoped and validated; sufficiency blocks weak required evidence. | Step 8 |
| Answer grounding | Step 11.5 runs inline after KB refinement and before response construction. Observation mode records truth metadata and never mutates responses. | Step 11.5 |
| Eval events | `EvalEventWriter` handles full turns and exact cache hits. Payloads include serialized tool evidence and full/synthesized `GroundingGuardResult`. | Step 11.5, Step 12 |
| Response contract | CE returns `ce_response.v1` with tools, sources, token usage, cache metadata, warnings, and `context_strategy`. Internal-only tool messages and full guard result stay off the public payload. | Step 13 |
| UI metadata preservation | Ask AI and document chat preserve rich assistant metadata in sessions, even where not all fields are rendered yet. | Step 14 |

### Still Not Current Runtime

| Area | Current Status | Why It Matters |
|---|---|---|
| UI execution-policy control surface | UI does not currently send `metadata.execution_policy`. Defaults apply unless backend/test callers provide policy metadata. | Users cannot yet choose model tier, max response tokens, allowed/blocked tools, or citation policy from UI. |
| UI debug/inspector surface | UI preserves `context_strategy`, `cache`, `token_usage`, and `execution_warnings`, but does not render a full debug inspector. | Operators must inspect session metadata/logs for advanced CE decisions. |
| Retrieval misscope trust gate | No Step 8 guard blocks or retries when singular-focus intent receives cross-document evidence. | Wrong-document evidence can still be plausible unless explicit filters/focus narrow retrieval. |
| Vector/text/lexical zero-hit telemetry | Logs expose the winning retrieval strategy more than each failed/threshold-rejected layer. | Harder to diagnose why vector/text retrieval did not contribute. |
| ToolGraphCompiler validation | Tool metadata is used at runtime, but there is no startup/seed-time compiler that validates all `provides/requires/input_contract/output_artifacts` relationships. | Bad tool metadata can surface only during user traffic. |
| Native MCP structured output everywhere | CE can consume structured-ish tool payloads, but the bridge still often parses serialized JSON/text tool results. | Native `outputSchema` / structured content would reduce parsing fragility. |
| Eval capture policy | Eval writer stores answer/evidence data in the internal eval store. Capture mode/sampling controls should be made explicit before human-facing dashboards or enforcement rollout. | Needed for privacy, storage, and tenant data governance. |
| Composite/external tools | Executor slots exist, but current trace does not validate live composite/external tool behavior. | Treat those paths as available architecture slots, not proven runtime product behavior. |
| `MCPContext.resources` | The field exists and is currently empty. | Future ad hoc resources/workflow artifacts need a real producer before code should depend on it. |

## 5. Appendix: Design Targets Still Not Current Runtime

These are the remaining cross-step improvements that matter most for robust referential follow-up behavior. They are not live behavior unless called out above.

| Step | Required Change | Why It Matters |
|---|---|---|
| Step 5A | Add a dedicated referential follow-up / focus-continuation classifier path. | Queries like "this case" and "that document" should be understood as focus-dependent even when they also look analytical. |
| Step 8 | Add retrieval misscope trust gating. | When singular-focus intent exists but top evidence spans unrelated documents, CE should retry narrowed search or surface low-confidence retrieval instead of proceeding silently. |
| Step 8 | Add vector/text/lexical layer telemetry. | Debugging bad retrieval should show result counts, top scores, threshold rejects, and applied scope for each retrieval layer. |
| Step 13 | Return richer search-strategy trace fields. | Debugging wrong answers should not require log archaeology. |
| Phase 3 | Align episodic memory summary contracts with active-focus continuity. | Long-term memory should support future working-memory focus without conflating facts across documents or projects. |

## 6. Appendix: Step 8 Future Improvements

Step 8 is the bridge between CE intelligence and MCP execution. The current design is production-safe for P0A, but these are the next non-current improvements to consider:

| Priority | Enhancement | Why It Matters | Recommended Shape |
|---|---|---|---|
| P0 | **Retrieval misscope trust gate** | CE should not confidently analyze the wrong document just because fallback retrieval returned something plausible. | When singular-focus intent exists but evidence spans unrelated docs, retry narrowed search or mark retrieval low-confidence before synthesis. |
| P1 | **Search observability by layer** | Current logs do not fully explain whether vector/text failed, returned zero, or fell below threshold before fallback won. | Log result counts, top scores, threshold rejects, and scope for vector/text/lexical layers. |
| P1 | **ToolGraphCompiler validation** | Bad `provides/requires/input_contract/output_artifacts` metadata should be caught before user traffic. | Validate tool metadata at MCP startup/seed time; fail seed or mark tool disabled if invalid. |
| P1 | **Native MCP structured output** | Parsing serialized tool JSON/text is still more fragile than native structured content. | Move gateway/tool executors toward `outputSchema` and structured content where SDK support is stable. |
| P1 | **Category/timeout-class-aware tool execution timeouts** | Search tools and LLM template tools have different latency profiles. | Use `timeout_class` or `category` metadata to bound each tool call inside the 20s Step 8 deadline. |
| P2 | **Multi-provider preference scoring** | Evidence planning currently prefers uploaded-document providers first and otherwise relies on available metadata, not rich source ranking. | Add optional provider priority/source-fit metadata and keep CE generic: highest safe priority, then strongest source fit. |
| P2 | **Artifact resource refs for large payloads** | Single-turn in-memory payloads are fine now; workflow execution will need replayable references. | Add `artifact_ref` support backed by workflow storage/S3/Mongo when Workflow Engine ships. |
| P2 | **Tool guardrails per tool metadata** | External/write tools need stricter validation than read-only retrieval. | Add metadata-driven input/output guardrails and require idempotency keys for side-effect tools. |
| P3 | **Tool-graph eval harness** | Trace fields tell us what happened; evals tell us whether it improved answers. | Record query type, selected tools, artifacts, truncation, focus state, and user feedback; tune contracts from data. |

Do not add these by hardcoding tool names in CE. The durable pattern is still: tool metadata declares capability and constraints, CE schedules and budgets generically, MCP executes and validates access.

---

*End of pipeline trace. Current-state claims validated against source code and local runtime verification in the workspace as of May 19, 2026. Proposed items marked **DESIGN TARGET** or listed in appendices are intentionally forward-looking.*
