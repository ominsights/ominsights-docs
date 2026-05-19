# Context Engine Architecture

> **Version:** 2.7.0
> **Last Updated:** May 19, 2026
> **Status:** Current runtime truth for `om-insights-context-engine/` after named route recipes, recipe-owned Pre-LLM profiles with runtime output contracts, recipe-name observability, recipe-owned DI containers, CE-owned evidence planning, and the pipeline/adapter/cache/memory/grounding splits.

## How To Use This Document

Use this as the readable current-state map. For operating law and fix-on-touch rules, read:

- `.ai-playbooks/ce-mcp-playbook.md`
- `.kiro/steering/context-engine.md`
- `ominsights-docs/platform/LIVE_QUERY_PIPELINE_TRACE.md`

If this file conflicts with live code, live code wins and this file must be updated immediately.

---

## North Star

Context Engine is the AI runtime brain. It owns:

- query pipeline orchestration
- context planning and memory loading
- prompt assembly
- MCP Server tool-stage orchestration
- evidence planning and evidence sufficiency decisions
- model routing and LLM invocation
- optional KB Pass 2 refinement
- answer grounding observation
- response-cache control
- async post-turn memory/eval bookkeeping

It does **not** own product state, vertical state, tool definitions, tool execution logs, document parsing, or document chunk production.

Service boundaries:

| Service | Owns | CE Relationship |
|---|---|---|
| Business Service | Auth, product state, vertical records, documents metadata, KB product state, billing/usage | CE receives trusted scope from BS and uses narrow BS adapters only |
| Context Engine | Runtime AI orchestration, session memory, summaries, eval events | Main subject of this doc |
| MCP Server | Tool registry, tool execution, document search runtime, tool execution logs | CE calls through the MCP adapter only |
| File Processing | Parsing, chunking, embeddings, document processing lifecycle | CE consumes retrieval outputs indirectly through MCP |

Rule: BS is the product control plane and system of record. CE and MCP are runtime engines.

---

## Request Entry

```text
Business Service proxy
  -> POST /v1/context-engine
  -> context_engine/api/routers/query.py
  -> context_engine/handler.py
  -> container.cache_interceptor()
  -> CacheInterceptor
  -> RecipeRequestProcessor
  -> ConversationalQueryRecipe
```

`context_engine/app.py` is only the stable `context_engine.app:app` import surface. Runtime app construction lives in:

- `bootstrap/app_factory.py`
- `bootstrap/lifespan.py`
- `bootstrap/runtime_warmup.py`
- `bootstrap/middleware.py`
- `bootstrap/error_handlers.py`
- `api/routes.py`
- `security/auth.py`
- `security/startup_guards.py`

Security rule: every `/v1/context-engine*` route needs an explicit auth/abuse decision. CE fails startup outside local/dev/test if `CE_API_KEY` is missing.

---

## Pipeline Shape

CE uses one in-process pipeline. Pre-LLM, LLM, KB refinement, grounding, and PostLLM are not separate network services.

Runtime execution units live under `context_engine/pipeline/executors/`; `context_engine/pipeline/phases/` and top-level `context_engine/phases/` are intentionally absent. "Phase" labels in trace docs are human-readable pipeline stages, not package names.

Network splitting phases would add latency and failure modes without a scaling benefit. Future extraction should happen by capability boundary, not by adding hops between every phase.

Best future extraction candidates:

| Capability | Why |
|---|---|
| PostLLM worker | Async, retryable, DLQ-friendly |
| Response cache sidecar | Mostly Redis-backed and stateless |
| Grounding/eval sidecar | Deterministic, no hot-path IO today |
| Session/memory service | Only if memory ownership grows beyond CE |

Current conversational query flow:

```text
CacheInterceptor
  -> exact response cache
  -> session semantic cache
  -> miss: RecipeRequestProcessor
      -> ConversationalQueryRecipe
          -> RunPreLLMProfileStep(conversational_query_pre_llm)
              -> validates conversational output contract
          -> LLMSynthesisStep
          -> KBRefinementStep
          -> AnswerGroundingStep
          -> PostLLMStep
          -> PublicResponseStep
```

Semantic-cache hit flow:

```text
CacheInterceptor
  -> validates and attaches session_cache_payload
  -> RecipeRequestProcessor
  -> ConversationalSemanticCacheContinuationRecipe
      -> RunPreLLMProfileStep(conversational_semantic_cache_pre_llm)
          -> SemanticCacheContextStep
          -> validates cache-hit output contract
      -> LLM
      -> grounding
      -> PostLLM hooks/bookkeeping
      -> public response
```

Structured extraction flow:

```text
api/routers/structured_extraction.py
  -> handler.process_structured_extraction_request()
  -> RecipeRequestProcessor
  -> StructuredExtractionRecipe
      -> RunPreLLMProfileStep(structured_extraction_pre_llm)
          -> validates tool-only output contract
      -> StructuredResponseStep
  -> raw structured payload response
```

Structured extraction is not part of the canonical answer-synthesis path.

Every route recipe stamps response metadata with top-level `context_strategy.recipe_name`. This field is present on normal conversational responses, semantic-cache continuations, exact-cache hits, and structured extraction responses so production metrics can be filtered by use case without inferring from route or tool state.

Exact response-cache hits are the only path that bypasses `RecipeRequestProcessor`. They still stamp `recipe_name` from the wrapped conversational query processor. Session-semantic hits are not a shortcut inside the query recipe; they run the dedicated semantic-cache continuation recipe.

---

## Recipe-Owned Pre-LLM Profiles

Pre-LLM is not an executor. Each route recipe owns a named profile that composes the universal step pool:

```text
pipeline/recipes/conversational_query/pre_llm_profile.py
  -> ContextNeedsStep
  -> ParallelStepGroup("context_loading")
      -> SessionMemoryLoadingStep
      -> KnowledgeBaseLoadingStep
      -> CrossSessionLoadingStep
  -> ContextPlanRefinementStep
  -> MCPContextAssemblyStep
  -> ToolExecutionStep
      -> tool discovery/selection/preparation
      -> CE evidence planning
      -> MCP provider execution/materialization
      -> sufficiency-aware consumer execution
  -> PromptBuildStep
```

Structured extraction has its own lean `pipeline/recipes/structured_extraction/pre_llm_profile.py`:

```text
pipeline/recipes/structured_extraction/pre_llm_profile.py
  -> ContextNeedsStep
  -> MCPContextAssemblyStep
  -> ToolExecutionStep
  -> ToolResultPreLLMResultStep
```

It intentionally skips session memory loading, KB loading, cross-session loading, context-plan refinement, and prompt building. Raw JSON extraction is tool-backed and does not pay conversational-query synthesis latency.

`RunPreLLMProfileStep` is the runtime boundary between a recipe-owned profile and downstream steps. Each recipe declares a `PreLLMProfileOutputContract` for the fields it actually needs:

| Recipe | Required profile output |
|---|---|
| `conversational_query` | `mcp_context`, `tool_result`, `langchain_memory`, `pre_llm_result.mcp_context`, `pre_llm_result.langchain_memory`, and non-empty `pre_llm_result.final_messages` |
| `conversational_semantic_cache_continuation` | validated interceptor-owned cache payload, `mcp_context`, `final_messages`, `pre_llm_result.mcp_context`, non-empty `pre_llm_result.final_messages` |
| `structured_extraction` | `mcp_context`, `tool_result`, and `pre_llm_result.mcp_context`; `final_messages` may stay empty and `langchain_memory` may be absent |

Rule: a broken profile must fail at the Pre-LLM boundary with a clear output-contract error. It must not drift into `LLMSynthesisStep`, `StructuredResponseStep`, or `PostLLMStep` and fail through a confusing missing attribute later.

Why Python recipes, not YAML now:

- there are only a few real runtime paths
- Python composition is easier to test and debug
- `pipeline/registry.py` exists as a passive future seam
- config-driven/YAML pipelines should wait until there are multiple real variants that need runtime selection

Rule: add a new use case with a new route, a new recipe folder, and a new Pre-LLM profile. Add a new shared step only when a future recipe might include/exclude/replace that capability. Shared steps live under `pipeline/steps/` and must not import from recipe folders.

---

## Scope Contract

Global Ask AI must not turn tool selection alone into document retrieval.

Executable retrieval scope is:

- `filters.document_id`
- `filters.document_ids`
- `filters.project_id`
- trusted active focus only when it contains concrete `document_id` or `document_ids`

Not executable scope:

- passive `document_filenames`
- filename-only active focus
- uploaded document inventory
- user selected a tool
- matter ID before BS resolves it to concrete document IDs

`filters.document_ids=[]` is an explicit zero-document scope. It must not fall back to all documents. Blank document IDs such as `[" "]` are not scope.

Rule: Business Service resolves product record scope. CE and MCP execute only concrete document/project scope.

---

## Evidence Planning

Evidence planning is CE-owned and runs inside `MCPServerToolStageAdapter` after tool selection/preparation and before MCP provider execution.

Current implementation:

| Concern | Live behavior |
|---|---|
| Required evidence | Planned deterministically from selected tool `requires`, provider `provides`, trusted scope, provider schema, and policy. |
| Optional evidence | Planned by a strict JSON LLM planner only when trusted scope exists, then validated against selected tools, provider catalog, source, budget, and sufficiency contracts. |
| Evidence provider | Phase 1 provider is MCP `document_search`, which provides `evidence_chunks` from uploaded documents. |
| Sufficiency | `EvidencePlanNode` carries `min_items`, `requires_citations`, and `on_insufficient`. Required consumers block when provider output is below the contract. Optional consumers may degrade. |
| Deduplication | Required and optional consumers sharing artifact/provider/source/scope reuse one provider node and merge target tools and strongest sufficiency. |
| Scope safety | Providers must support the exact planned scope fields. CE will not plan `document_ids=[]` through a provider that can only accept `document_id`. |
| Planner failure | Bad/missing planner output records `planner_invalid` and CE does not guess evidence. |

Rules:

- CE decides whether evidence is required, optional, missing, or insufficient.
- MCP executes selected provider tools and returns artifacts; MCP resolvers should remain mechanical input enrichment.
- Filenames help the optional planner judge relevance but are labels only, never retrieval scope.
- Legacy artifact auto-materialization remains only for non-evidence artifacts and compatibility paths when no CE evidence plan exists.

---

## Adapter Boundaries

External service communication lives under `adapters/`.

| Adapter | Home | Rule |
|---|---|---|
| Business Service KB | `adapters/business_service/` | Narrow capability client. Owns HTTP URL, retries, timeout, auth headers, trace propagation |
| MCP Server | `adapters/mcp_server/` | The only CE outbound path to MCP. Owns discovery, selection, preparation, execution, recovery, materialization, transport, postprocessing |

Do not add ad hoc `httpx`, SDK, or env lookups in pipeline steps, prompt builders, cache code, grounding, or memory modules.

---

## Cache Architecture

Cache is split by extraction boundary:

```text
cache/
  interceptor.py              # public response-cache facade
  exact_cache_hit_hooks.py    # cache_hit_served hook dispatch
  request_enrichment.py       # recent-message enrichment before lookup
  write_eligibility.py        # should write response cache?
  core/                       # scope, signature, embedding, similarity primitives
  response/                   # exact cache, session semantic cache, write-back, stats
  tool/                       # MCP tool-result cache
```

Rules:

- cache failures always fail open
- Redis down means miss/no-write, not process-local fallback
- response-cache keys use `RequestExecutionSignature`
- exact cache hits must emit stored or synthesized grounding metadata
- session semantic hits run the dedicated `conversational_semantic_cache_continuation` recipe
- semantic-cache payloads are accepted only when attached by `CacheInterceptor`, not by client metadata

Tool cache is split into:

- `cache/tool/mcp_tool_cache.py` facade
- `cache/tool/exact_strategy.py`
- `cache/tool/semantic_strategy.py`
- `cache/tool/key_builder.py`

---

## Memory Architecture

Memory only owns conversation state. It does not own LLM providers or Business Service HTTP.

```text
memory/
  context_loading/   # session/context reads before LLM
  session_memory/    # Redis and in-memory session stores
  session_checkpoints/   # session_memory_checkpoints store
  compression/       # compression strategies that receive LLM dependency
  persistence/       # post-turn writes
```

Persistence is split by write concern:

- `persistence_coordinator.py` orchestrates PostLLM writes
- `session_writer.py` owns session-store writes, rolling summaries, compression/rollup
- `session_checkpoint_writer.py` owns Mongo session checkpoints and retry
- `message_conversion.py` owns LangChain/CE message conversion
- `turn_metadata.py` owns vertical-agnostic metadata extraction

---

## Fusion Architecture

Fusion is split by responsibility:

```text
fusion/
  planning/       # context needs, active focus, plan refinement
  assembly/       # MCPContext and KB context mapping
  prompt/         # prompt composition and message building
  optimization/   # SmartContextManager and context budget helpers
```

Smart context optimization is split into:

- `smart_context_manager.py` orchestration
- `history_window.py`
- `resources.py`
- `tool_results.py`
- `models.py`

Rule: planning and prompting are different concerns. Do not add new work back to a flat `fusion/` root.

---

## Grounding And Eval

Answer Grounding Guard runs in observation mode after KB refinement and before public response construction.

Homes:

- `grounding/default_guard.py`
- `grounding/mode_deriver.py`
- `grounding/evidence_extractor.py`
- `grounding/constraints.py`
- `grounding/models.py`
- `grounding/evaluation/*`

Rules:

- no network IO in the hot-path guard
- guard errors fail open
- observation mode never modifies response text
- public response gets response-safe top-level guard fields
- full guard result stays internal for cache/eval
- eval events belong in `context-engine.eval_events`

---

## KB Two-Pass Architecture

Pass 1:

- ambient KB shapes the main response
- policies, style guides, terminology may appear in prompt context
- templates/checklists/exemplars do not get dumped blindly into Pass 1

Pass 2:

- user-selected templates/checklists/exemplars refine structure
- Pass 1 remains source of truth
- Pass 2 must fail open to Pass 1 on parse, validation, timeout, or exception

KB refinement is split into:

- `pipeline/executors/kb_refinement/default_kb_refinement_executor.py`
- `constants.py`
- `context_blocks.py`
- `response_parser.py`
- `fact_validator.py`

---

## Protocol And Model Ownership

Protocols live beside the domain they govern:

- `cache/protocols.py`
- `grounding/protocols.py`
- `adapters/business_service/protocols.py`
- `adapters/mcp_server/protocols.py`
- `fusion/protocols.py`
- `memory/*/protocols.py`
- `pipeline/executors/*/protocols.py`
- `pipeline/executors/protocols.py`
- `pipeline/protocols.py`

Do not recreate `context_engine/core/` as a central protocol registry.

Models follow the same rule:

- shared request/response/pipeline-result/policy contracts stay in `context_engine/models/`
- domain-owned models live beside their owner, for example `grounding/models.py`, `grounding/evaluation/models.py`, `cache/tool/models.py`, `adapters/mcp_server/models.py`, `pipeline/executors/llm/models.py`, `memory/context_loading/models.py`

---

## DI Architecture

`CoreInfraContainer` is the foundation-story map. Provider factories, env overlays, guards, and validation live under `di/infra/`.

`ContextEngineContainer` is the pipeline-story composition root. Reusable capability provider families live under `di/containers/`; route recipe/profile/executor/processor wiring lives under `di/recipes/`.

```text
CoreInfraContainer
  -> ContextEngineContainer
       -> CachingContainer
       -> MCPServerAdapterContainer
       -> ContextLoadingContainer
       -> FusionContainer
       -> ModelRoutingContainer
       -> AnswerQualityContainer
       -> PostTurnContainer
       -> ConversationalQueryContainer
       -> ConversationalSemanticCacheContinuationContainer
       -> StructuredExtractionContainer
```

Route recipe containers declare only the capabilities their use case needs:

| Container | Owns | Deliberately Does Not Own |
|---|---|---|
| `ConversationalQueryContainer` | conversational Pre-LLM runner, LLM executor, KB refinement executor, grounding executor, PostLLM executor, recipe, processor | route handler, cache interceptor, shared infra singletons |
| `ConversationalSemanticCacheContinuationContainer` | cache-hit Pre-LLM runner, LLM executor, grounding executor, PostLLM executor, recipe, processor | full conversational context loading, MCP tool execution, query route handler |
| `StructuredExtractionContainer` | lean tool-only Pre-LLM runner, structured extraction recipe, processor | session memory, KB loading, prompt build, LLM synthesis, KB refinement, grounding, PostLLM |

Recipe-level parent aliases are intentionally not exposed. Runtime consumers use `container.conversational_query.processor()`, `container.conversational_semantic_cache_continuation.processor()`, `container.structured_extraction.processor()`, or the specific recipe container provider directly. The parent `cache_interceptor` remains the conversational query route entry because exact cache hits can bypass the full recipe and session-semantic hits select the semantic-cache recipe.

Typed settings are validated views over YAML:

- `config/settings/llm.py`
- `config/settings/post_llm.py`

YAML remains the source of truth. New container-read config keys must update:

1. `context_engine/config/context_engine_config.yaml`
2. typed settings when the section has one
3. `ConfigValidator.STRUCTURAL_REQUIRED_KEYS`
4. deployment-safety tests

---

## Evolution Rules

Do:

- keep `RecipeRequestProcessor` as a telemetry/error wrapper for exactly one named recipe
- add new request paths as named recipes with their own `pre_llm_profile.py` and `di/recipes/{use_case}.py`
- add new capability steps only when a pipeline may include/exclude/replace them
- keep current cache-hit selection inside `CacheInterceptor`; extract `CacheHitRecipeSelector` only when exact/semantic/miss is no longer the whole decision table
- keep external communication behind narrow adapters
- keep runtime vertical-agnostic and metadata-driven
- preserve `context_strategy` as the flight recorder
- run full CE tests for contract/pipeline/cache/grounding changes

Do not:

- split Pre-LLM, LLM, and PostLLM into network services by default
- recreate `context_engine/service/`
- recreate `ContextEnginePipelineOrchestrator`
- put structured extraction branches inside conversational query
- recreate `cache/dedup/`, `cache/session/`, or broad helper drawers
- put Business Service HTTP calls under `memory/`
- put provider-specific LLM wrappers under `memory/`
- hardcode vertical/domain behavior in CE core Python
- infer document retrieval scope from tool choice alone

## What To Add Where

| Need | Location |
|---|---|
| New CE endpoint/use case | `context_engine/api/routers/*`, `context_engine/handler.py`, `context_engine/pipeline/recipes/{use_case}/`, `context_engine/di/recipes/{use_case}.py` |
| New Pre-LLM capability | `context_engine/pipeline/steps/pre_llm/*`, then compose in the recipe's `pre_llm_profile.py` |
| New reusable pipeline step | `context_engine/pipeline/steps/*` |
| New LLM/KB/grounding/PostLLM implementation | `context_engine/pipeline/executors/{capability}/` behind the owning protocol |
| New CE -> MCP behavior | `context_engine/adapters/mcp_server/{discovery,selection,preparation,execution,recovery,materialization,postprocessing}` |
| New CE -> BS read | `context_engine/adapters/business_service/` as a narrow capability client |
| New evidence provider decision | CE `evidence/` plus MCP metadata/materialization support, not MCP resolver guessing |
| New MCP tool | `om-insights-mcp-servers/scripts/tool_catalog/tools/*.json`; template tools first for vertical prompt work |
