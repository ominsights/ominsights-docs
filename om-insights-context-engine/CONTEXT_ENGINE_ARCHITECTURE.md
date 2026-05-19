# Context Engine Architecture

> **Version:** 2.0.0  
> **Last Updated:** May 18, 2026  
> **Status:** Current runtime truth for `om-insights-context-engine/` after the pipeline, adapter, cache, memory, grounding, and large-file split work.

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
  -> ContextEnginePipelineOrchestrator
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

Network splitting phases would add latency and failure modes without a scaling benefit. Future extraction should happen by capability boundary, not by adding hops between every phase.

Best future extraction candidates:

| Capability | Why |
|---|---|
| PostLLM worker | Async, retryable, DLQ-friendly |
| Response cache sidecar | Mostly Redis-backed and stateless |
| Grounding/eval sidecar | Deterministic, no hot-path IO today |
| Session/memory service | Only if memory ownership grows beyond CE |

Current query flow:

```text
CacheInterceptor
  -> exact response cache
  -> session semantic cache
  -> ContextEnginePipelineOrchestrator
      -> QueryPipelineRecipe
          -> QueryPreLLMStep
          -> QueryStructuredPassthroughStep
          -> QueryLLMSynthesisStep
          -> QueryKBRefinementStep
          -> QueryAnswerGroundingStep
          -> QueryPostLLMStep
          -> QueryPublicResponseStep
```

Semantic-cache hit flow:

```text
CacheInterceptor
  -> session_cache_payload
  -> ContextEnginePipelineOrchestrator
  -> SemanticCacheContinuationRecipe
      -> lightweight prompt from cached evidence
      -> LLM
      -> grounding
      -> PostLLM hooks/bookkeeping
      -> public response
```

Structured extraction flow:

```text
api/routers/structured_extraction.py
  -> pipeline/recipes/structured_extraction/*
  -> tool-only path
  -> raw structured payload response
```

Structured extraction is not part of the canonical answer-synthesis path.

---

## Pre-LLM Recipe

`DefaultPreLLMPhase` is a thin adapter. Its internals are an explicit Python-composed recipe:

```text
pipeline/recipes/pre_llm.py
  -> ContextNeedsStep
  -> SessionAndResourceLoadingStep
  -> ContextPlanRefinementStep
  -> MCPContextAssemblyStep
  -> ToolExecutionStep
  -> PromptBuildStep
```

Why Python recipes, not YAML now:

- there are only a few real runtime paths
- Python composition is easier to test and debug
- `pipeline/registry.py` exists as a passive future seam
- config-driven/YAML pipelines should wait until there are multiple real variants that need runtime selection

Rule: add a new step only when a future pipeline might include/exclude/replace that capability. Do not turn every private helper into a step.

---

## Scope Contract

Global Ask AI must not turn tool selection alone into document retrieval.

Executable retrieval scope is:

- `filters.document_id`
- `filters.document_ids`
- `filters.project_id`
- trusted active focus only where the current code explicitly supports it

Not executable scope:

- passive `document_filenames`
- uploaded document inventory
- user selected a tool
- matter ID before BS resolves it to concrete document IDs

Rule: Business Service resolves product record scope. CE and MCP execute only concrete document/project scope.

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
- session semantic hits still run LLM, grounding, and PostLLM hooks/bookkeeping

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

- `default_kb_refinement_phase.py`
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
- `pipeline/phases/*/protocols.py`
- `pipeline/protocols.py`

Do not recreate `context_engine/core/` as a central protocol registry.

Models follow the same rule:

- shared request/response/phase/policy contracts stay in `context_engine/models/`
- domain-owned models live beside their owner, for example `grounding/models.py`, `grounding/evaluation/models.py`, `cache/tool/models.py`, `adapters/mcp_server/models.py`, `pipeline/phases/llm/models.py`, `memory/context_loading/models.py`

---

## DI Architecture

`CoreInfraContainer` is the foundation-story map. Provider factories, env overlays, guards, and validation live under `di/infra/`.

`ContextEngineContainer` is the pipeline-story map. Feature provider families live under `di/containers/`.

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

- keep the orchestrator as recipe selector and top-level error translator
- add new request paths as named recipes
- add new capability steps only when a pipeline may include/exclude/replace them
- keep external communication behind narrow adapters
- keep runtime vertical-agnostic and metadata-driven
- preserve `context_strategy` as the flight recorder
- run full CE tests for contract/pipeline/cache/grounding changes

Do not:

- split Pre-LLM, LLM, and PostLLM into network services by default
- recreate `context_engine/service/`
- recreate `cache/dedup/`, `cache/session/`, or broad helper drawers
- put Business Service HTTP calls under `memory/`
- put provider-specific LLM wrappers under `memory/`
- hardcode vertical/domain behavior in CE core Python
- infer document retrieval scope from tool choice alone

