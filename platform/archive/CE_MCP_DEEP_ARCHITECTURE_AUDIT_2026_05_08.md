# CE/MCP Deep Architecture Audit

> **NOT CURRENT RUNTIME TRUTH.** Historical audit snapshot from May 8, 2026. It mentions pre-refactor names such as `ContextEngineService`, `core/interfaces.py`, and phase-era wiring. Use `om-insights-context-engine/CONTEXT_ENGINE_ARCHITECTURE.md`, `platform/LIVE_QUERY_PIPELINE_TRACE.md`, `.ai-playbooks/ce-mcp-playbook.md`, and `.kiro/steering/context-engine.md` for current CE/MCP architecture law.

_Generated from live repository scans on 2026-05-08. Scope: `om-insights-context-engine/` and `om-insights-mcp-servers/`. Analysis only; no service code changes._

## Executive Summary

- The CE/MCP service boundary is mostly healthy: no Python import cycles were found inside either package, and no code imports cross the CE <-> MCP service boundary.
- CE largely preserves the protocol-first architecture. `ContextEngineService` and phase implementations depend on protocols; the main remaining type-boundary gap is `CacheInterceptor` typing its wrapped service as the concrete `ContextEngineService`.
- The largest code-health risks are concentrated and visible: CE `context_engine/client/mcp/client.py` is 1,691 lines, MCP `scripts/seed_tools.py` is 1,306 lines, and MCP `document_search.py` is 621 lines. These files are where future feature work is most likely to create regressions.
- The Answer Grounding Guard is positioned correctly in the CE pipeline and the eval hook payload now carries tool evidence and guard metadata, but eval text capture still needs a production retention/sampling policy before dashboards or broad production visibility.
- AWS/prod safety has improved with CE API-key startup enforcement, local LLM provider blocking, and DB ownership guards, but CE CORS/body logging and MCP internal cache invalidation need tighter production posture.
- MCP horizontal scaling has one important hidden risk: the registry supports Redis invalidation, but app startup currently initializes it without Redis. Multiple MCP tasks can serve stale tool metadata unless distributed invalidation is wired or the route is proven single-task/private.
- MCP retrieval configuration is less centralized than CE: embedding provider/model, vector index name, and HTTP client lifecycle still live in executor modules/env lookups rather than the DI/config boundary.
- Vertical/domain-specific terms still exist in core CE grounding heuristics and MCP auto-document resolution. They are data-like heuristics and should move to YAML/tool metadata as fix-on-touch work to keep the platform vertical agnostic.
- Most broad exception handling is intentional fail-open IO-boundary behavior, but several paths should add richer context and distinguish expected degradation from silent correctness loss.

## Sources Checked

- `.kiro/steering/context-engine.md` for CE/MCP engineering standards, pipeline shape, protocol-first DI, DB ownership, and known debt.
- `.ai-playbooks/ce-mcp-playbook.md` for operational boundaries, DB ownership, and cross-service contract checks.
- Every Python file under the two service repositories, excluding virtualenv/cache/build folders.
- Targeted source reads of CE service, phases, cache, grounding, DI containers, MCP app, registry, executor, document search, resolver, seed script, and config modules.

## Part A: File Size & Complexity Audit

Threshold: files over 300 lines are flagged. Test files are included because large fixtures often hide product contract drift, but production priorities focus on non-test modules.

| File | Lines | Over 300? | Responsibilities Mixed | Recommended Split | Safe? |
|---|---:|---|---|---|---|
| CE: `context_engine/__init__.py` | 1 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/api/__init__.py` | 4 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/api/routers/__init__.py` | 5 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/api/routers/health.py` | 71 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/api/routers/query.py` | 169 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/app.py` | 183 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/cache/__init__.py` | 36 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/cache/core/__init__.py` | 6 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/cache/core/cache_scope.py` | 74 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/cache/core/embedding_service.py` | 95 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/cache/core/request_execution_signature.py` | 113 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/cache/core/similarity_evaluator.py` | 185 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/cache/dedup/__init__.py` | 7 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/cache/dedup/cache_interceptor.py` | 552 | Yes | Exact/session cache orchestration, policy signature handling, cache-hit response construction, hook scheduling, and cache writes live in one wrapper. | Extract cache-hit response builder and hook/event payload builder; add a service protocol for wrapped service dependency. | Safe with exact/semantic cache tests and guard-metadata cache-hit tests. |
| CE: `context_engine/cache/dedup/cache_stats.py` | 135 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/cache/dedup/exact_match_cache.py` | 156 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/cache/dedup/semantic_cache_v2.py` | 264 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/cache/dedup/tiered_cache.py` | 210 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/cache/session/__init__.py` | 11 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/cache/session/eligibility.py` | 153 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/cache/session/session_semantic_cache.py` | 404 | Yes | Semantic cache embedding, scope-aware keying, Redis meta/index storage, scoring, and fallback are mixed. | Extract embedding/index adapter and match scorer. Keep signature-aware meta key contract untouched. | Safe with tier2 signature isolation tests. |
| CE: `context_engine/cache/tool/__init__.py` | 4 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/cache/tool/mcp_tool_cache.py` | 587 | Yes | Redis store, semantic similarity, cache key/scope construction, stats, fallback, and health behavior are combined. | Separate cache store, semantic matcher, and scope/key builder; keep public cache interface unchanged. | Safe with existing tool-cache tests plus project_id/document_ids scope cases. |
| CE: `context_engine/client/__init__.py` | 1 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/client/mcp/__init__.py` | 1 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/client/mcp/artifacts.py` | 355 | Yes | Artifact extraction, graph building, dependency closure, and prompt token reduction are together. | Split graph/dependency utilities from prompt reduction only if artifact features expand. | Safe with artifact DAG tests. |
| CE: `context_engine/client/mcp/client.py` | 1691 | Yes | Tool discovery, tool policy, duplicate collapse, request-scope injection, artifact materialization, prompt safety, retrieval recovery, execution budgeting, and result shaping are still concentrated in one client class. | Extract MCP tool selection/policy, request-scope injector, artifact materializer, retrieval recovery, and result-budgeting collaborators behind small protocols. Keep MCPClient as the coordinator. | Mostly safe if extracted behavior-preserving with existing MCP client tests plus active-tool/project-scope regressions. |
| CE: `context_engine/client/mcp/interfaces/__init__.py` | 1 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/client/mcp/interfaces/interfaces.py` | 87 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/client/mcp/models.py` | 27 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/client/mcp/observability/__init__.py` | 1 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/client/mcp/observability/tracer_adapter.py` | 187 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/client/mcp/postprocessors.py` | 226 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/client/mcp/prompt_safety.py` | 251 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/client/mcp/tool_executor.py` | 188 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/client/mcp/tool_loader.py` | 275 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/client/mcp/tool_selector.py` | 148 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/client/mcp/transport.py` | 236 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/config/__init__.py` | 17 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/config/cache_config.py` | 82 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/config/cors.py` | 48 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/config/validator.py` | 87 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/core/__init__.py` | 12 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/core/interfaces.py` | 351 | Yes | Many protocols share one file, making it central but long. | Do not split yet unless protocol count doubles; this is the intentional protocol source-of-truth. | Safe as-is; splitting could create import churn. |
| CE: `context_engine/core/phases.py` | 172 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/di/__init__.py` | 24 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/di/container_manager.py` | 91 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/di/context_engine_container.py` | 426 | Yes | Feature composition root wires cache, MCP, grounding, evaluation, phases, and service in one file. | Potential future split into cache_container, grounding_container, and phase_container; keep current root as explicit composition point. | Safe if dependency-injector overrides/tests remain intact. |
| CE: `context_engine/di/core_infra_container.py` | 429 | Yes | Runtime config overrides, LLM construction, Mongo validation, Redis/session/memory providers, and telemetry infra sit in one root container. | Split only if provider count grows: llm_config.py/provider factories and storage providers can become helper modules. | Safe if container startup tests cover prod guards. |
| CE: `context_engine/di/mcp_client_container.py` | 76 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/evaluation/__init__.py` | 6 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/evaluation/event_store.py` | 69 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/evaluation/event_writer.py` | 136 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/exceptions/__init__.py` | 18 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/exceptions/base.py` | 56 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/exceptions/configuration.py` | 38 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/exceptions/external.py` | 142 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/exceptions/registration.py` | 81 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/exceptions/service.py` | 143 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/exceptions/validation.py` | 37 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/fusion/__init__.py` | 20 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/fusion/active_focus_resolver.py` | 200 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/fusion/context_needs_detector.py` | 250 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/fusion/context_plan_refiner.py` | 280 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/fusion/kb_resolution_mapper.py` | 87 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/fusion/mcp_context_assembler.py` | 106 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/fusion/message_builder.py` | 187 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/fusion/prompt_builder.py` | 329 | Yes | Prompt assembly, evidence formatting, source handling, and fallback rendering are together. | Extract evidence formatter/source formatter if prompt variants expand. | Safe with prompt snapshot tests. |
| CE: `context_engine/fusion/prompt_composer.py` | 142 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/fusion/smart_context_manager.py` | 669 | Yes | Token accounting, ranking, budget planning, truncation, and fallback behavior are mixed. | Split into budget planner, evidence ranker, and truncation policy helpers. | Safe if context strategy snapshots/token-budget tests cover before/after behavior. |
| CE: `context_engine/grounding/__init__.py` | 7 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/grounding/constraints.py` | 80 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/grounding/default_guard.py` | 327 | Yes | Guard orchestration, deterministic checks, claim-pattern heuristics, and action mapping are in one file. | Move claim patterns to config and extract check functions only if new checks arrive. | Safe in observation mode with golden guard fixtures. |
| CE: `context_engine/grounding/evidence_extractor.py` | 262 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/grounding/mode_deriver.py` | 144 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/handler.py` | 33 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/memory/__init__.py` | 17 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/memory/session_checkpoints/__init__.py` | 1 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/memory/session_checkpoints/session_checkpoint_store.py` | 182 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/memory/compression_strategy.py` | 311 | Yes | Compression heuristics, token estimates, and thresholds are mixed. | Extract token estimator if reused by prompt/cache modules. | Safe with strategy tests. |
| CE: `context_engine/memory/context_loader.py` | 251 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/memory/intelligent_compressor.py` | 323 | Yes | Conversation compression prompt logic, thresholds, and LLM invocation sit together. | Extract prompt templates and compression policy if more strategies are added. | Safe with compressor tests. |
| CE: `context_engine/memory/kb_context_loader.py` | 240 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/memory/langchain_history_adapter.py` | 126 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/memory/local_llm.py` | 197 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/memory/parallel_context_loader.py` | 212 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/memory/persistence_coordinator.py` | 577 | Yes | Session-memory writes, rolling summaries, Mongo summary persistence, session checkpoint checkpointing, retries, and graceful-degradation behavior are mixed. | Extract session writer, summary checkpoint writer, and retry/backoff helper while preserving fail-open semantics. | Safe but needs persistence-path tests and no-regression checks around background PostLLM. |
| CE: `context_engine/memory/session_memory/__init__.py` | 1 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/memory/session_memory/inmemory_session_memory_store.py` | 240 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/memory/session_memory/redis_session_memory_store.py` | 346 | Yes | Redis connection behavior, serialization, summaries, and fallback are in one store. | Extract serializers and Redis key helpers if persistence behavior changes. | Safe with memory persistence tests. |
| CE: `context_engine/memory/session_memory/session_memory_store.py` | 59 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/memory/token_aware_llm.py` | 62 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/models/__init__.py` | 37 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/models/business_context.py` | 20 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/models/cache_models.py` | 43 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/models/context_loading.py` | 24 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/models/context_needs.py` | 9 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/models/context_strategy.py` | 193 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/models/execution_policy.py` | 64 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/models/execution_warning.py` | 39 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/models/grounding.py` | 104 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/models/mcp_context.py` | 90 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/models/mcp_response.py` | 331 | Yes | MCP raw response schemas, summaries, and budget metadata are in one model file. | No split needed unless models become independently versioned. | Safe to leave. |
| CE: `context_engine/models/model_selection.py` | 15 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/models/phase_results.py` | 48 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/models/request.py` | 110 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/models/session.py` | 32 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/models/style_extraction.py` | 19 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/models/tool_result_envelope.py` | 26 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/observability/__init__.py` | 8 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/observability/safe_payloads.py` | 31 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/observability/telemetry_coordinator.py` | 319 | Yes | Telemetry event assembly, stage timing, warnings, and log emission are together. | No immediate split; it is the observability boundary. | Safe to leave. |
| CE: `context_engine/phases/__init__.py` | 18 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/phases/kb_refinement/__init__.py` | 3 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/phases/kb_refinement/default_kb_refinement_phase.py` | 738 | Yes | KB refinement orchestration, prompt/evidence assembly, source extraction, validation, and constraint checks live together. | Extract KB refinement prompt/evidence builder and refinement validator; leave phase as protocol-based orchestration. | Safe with golden KB refinement and source-preservation tests. |
| CE: `context_engine/phases/kb_refinement/style_extractor.py` | 127 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/phases/llm/__init__.py` | 6 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/phases/llm/default_llm_phase.py` | 163 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/phases/llm/model_selector.py` | 44 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/phases/post_llm/__init__.py` | 6 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/phases/post_llm/default_post_llm_phase.py` | 545 | Yes | Persistence scheduling, turn signal tracking, hook fanout, payload construction, and background backpressure live together. | Extract post-turn hook payload builder and background task/backpressure helper if the phase grows again. | Safe if turn_completed/cache_hit hook payload tests remain green. |
| CE: `context_engine/phases/pre_llm/__init__.py` | 9 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/phases/pre_llm/default_pre_llm_phase.py` | 450 | Yes | Context-needs detection, memory/resource loading, focus resolution, MCP execution, prompt building, and fallback context are coordinated in one phase. | Leave as phase coordinator; extract only if sub-step payload construction grows. Current concurrency shape is intentional. | Safe only with full PreLLM pipeline tests. |
| CE: `context_engine/resources/__init__.py` | 1 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/service/__init__.py` | 6 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/service/context_engine_service.py` | 544 | Yes | Pipeline orchestration, semantic cache path, KB refinement, grounding guard assembly, response shaping, and PostLLM scheduling live in the service. | Keep orchestration here, but group grounding collaborators in a small injected component only if constructor growth continues. | Moderate risk; preserve three-phase architecture and avoid moving orchestration into phases. |
| CE: `context_engine/tests/__init__.py` | 1 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/tests/golden/__init__.py` | 2 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/tests/golden/grounding/__init__.py` | 2 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/tests/golden/grounding/test_grounding_guard_golden.py` | 135 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/tests/test_concurrent_sessions.py` | 514 | Yes | Multiple responsibilities detected by size; detailed split not individually inspected beyond line-count threshold. | Review before next feature in this file; extract cohesive helpers with tests. | Depends on behavior coverage. |
| CE: `context_engine/tests/test_context_needs_loading.py` | 627 | Yes | Multiple responsibilities detected by size; detailed split not individually inspected beyond line-count threshold. | Review before next feature in this file; extract cohesive helpers with tests. | Depends on behavior coverage. |
| CE: `context_engine/tests/test_deployment_safety.py` | 73 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/tests/test_eval_event_writer.py` | 183 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/tests/test_grounding_guard.py` | 344 | Yes | Multiple responsibilities detected by size; detailed split not individually inspected beyond line-count threshold. | Review before next feature in this file; extract cohesive helpers with tests. | Depends on behavior coverage. |
| CE: `context_engine/tests/test_grounding_service_cache.py` | 263 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/tests/test_mcp_client_active_tools.py` | 360 | Yes | Multiple responsibilities detected by size; detailed split not individually inspected beyond line-count threshold. | Review before next feature in this file; extract cohesive helpers with tests. | Depends on behavior coverage. |
| CE: `context_engine/tests/test_mcp_integration.py` | 107 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/tests/test_mcp_response_sources.py` | 68 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/tests/test_model_routing.py` | 106 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/tests/test_p1_cache_and_hooks.py` | 219 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/tests/test_post_llm_persistence.py` | 200 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/tests/test_project_scope_contract.py` | 43 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/tests/test_prompt_safety.py` | 179 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/tests/test_public_response_warnings.py` | 43 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/tests/test_request_model_validation.py` | 25 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `context_engine/tests/test_session_summary_endpoint.py` | 63 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `infra/app.py` | 15 | No | No major mix flagged in this audit. | None. | N/A |
| CE: `infra/stacks/context_engine_stack.py` | 304 | Yes | Lambda/API/VPC/security/env wiring are in one stack. | Split constructs only if infra grows beyond CE stack ownership. | Safe with CDK synth. |
| MCP: `mcp_server/__init__.py` | 13 | No | No major mix flagged in this audit. | None. | N/A |
| MCP: `mcp_server/api/__init__.py` | 1 | No | No major mix flagged in this audit. | None. | N/A |
| MCP: `mcp_server/api/internal_routes.py` | 45 | No | No major mix flagged in this audit. | None. | N/A |
| MCP: `mcp_server/app.py` | 332 | Yes | FastAPI app setup, lifespan, Mongo clients, registry init, routes, and SSE transport are in one file. | Extract lifespan resource builder and registry wiring if app grows; wire Redis invalidation here. | Safe with startup/lifespan tests. |
| MCP: `mcp_server/core/__init__.py` | 22 | No | No major mix flagged in this audit. | None. | N/A |
| MCP: `mcp_server/core/interfaces.py` | 285 | No | No major mix flagged in this audit. | None. | N/A |
| MCP: `mcp_server/di/__init__.py` | 24 | No | No major mix flagged in this audit. | None. | N/A |
| MCP: `mcp_server/di/container_manager.py` | 94 | No | No major mix flagged in this audit. | None. | N/A |
| MCP: `mcp_server/di/executor_container.py` | 210 | No | No major mix flagged in this audit. | None. | N/A |
| MCP: `mcp_server/exceptions/__init__.py` | 25 | No | No major mix flagged in this audit. | None. | N/A |
| MCP: `mcp_server/exceptions/tool_exceptions.py` | 161 | No | No major mix flagged in this audit. | None. | N/A |
| MCP: `mcp_server/executor/__init__.py` | 43 | No | No major mix flagged in this audit. | None. | N/A |
| MCP: `mcp_server/executor/embeddings.py` | 69 | No | No major mix flagged in this audit. | None. | N/A |
| MCP: `mcp_server/executor/handlers/__init__.py` | 19 | No | No major mix flagged in this audit. | None. | N/A |
| MCP: `mcp_server/executor/handlers/base.py` | 85 | No | No major mix flagged in this audit. | None. | N/A |
| MCP: `mcp_server/executor/handlers/core/__init__.py` | 11 | No | No major mix flagged in this audit. | None. | N/A |
| MCP: `mcp_server/executor/handlers/core/document_search.py` | 621 | Yes | Input validation, document/project scope resolution, vector/text/overview search strategies, metadata shaping, and result formatting are in one handler. | Extract scope resolver, search strategy runner, and result formatter. Keep DocumentSearchHandler as protocol-compatible orchestrator. | Safe with document_search regression tests for document_id, document_ids, project_id, empty results, and fallback search. |
| MCP: `mcp_server/executor/handlers/registry.py` | 73 | No | No major mix flagged in this audit. | None. | N/A |
| MCP: `mcp_server/executor/llm_client.py` | 451 | Yes | OpenAI, Bedrock, local deterministic model, routing, retry/timeout, and factory logic are in one client module. | Split provider clients/factory and move timeout/provider config into container-managed config. | Safe with provider-factory tests and prod local-provider guard tests. |
| MCP: `mcp_server/executor/native_executor.py` | 168 | No | No major mix flagged in this audit. | None. | N/A |
| MCP: `mcp_server/executor/resolvers/__init__.py` | 26 | No | No major mix flagged in this audit. | None. | N/A |
| MCP: `mcp_server/executor/resolvers/auto_document_resolver.py` | 603 | Yes | Query intent parsing, alias detection, document scoring, vector/text matching, and fallback selection are mixed with domain-specific patterns. | Move patterns to config/tool metadata and split intent parser from resolver/scorer. | Moderate risk; needs resolver golden cases before refactor. |
| MCP: `mcp_server/executor/resolvers/base.py` | 156 | No | No major mix flagged in this audit. | None. | N/A |
| MCP: `mcp_server/executor/resolvers/client_resolver.py` | 86 | No | No major mix flagged in this audit. | None. | N/A |
| MCP: `mcp_server/executor/resolvers/document_resolver.py` | 303 | Yes | Document lookup, ranking, fallback, and result shaping are together. | No urgent split; align with auto resolver extraction later. | Safe with resolver tests. |
| MCP: `mcp_server/executor/template_executor.py` | 289 | No | No major mix flagged in this audit. | None. | N/A |
| MCP: `mcp_server/executor/tool_executor.py` | 355 | Yes | Input resolution, tool lookup, execution dispatch, result logging, and analytics update coordination are in one executor. | Keep as coordinator; extract execution log writer if logging grows. | Safe with executor integration tests. |
| MCP: `mcp_server/models/__init__.py` | 25 | No | No major mix flagged in this audit. | None. | N/A |
| MCP: `mcp_server/models/execution.py` | 62 | No | No major mix flagged in this audit. | None. | N/A |
| MCP: `mcp_server/models/execution_result.py` | 91 | No | No major mix flagged in this audit. | None. | N/A |
| MCP: `mcp_server/models/tool.py` | 223 | No | No major mix flagged in this audit. | None. | N/A |
| MCP: `mcp_server/registry/__init__.py` | 10 | No | No major mix flagged in this audit. | None. | N/A |
| MCP: `mcp_server/registry/tool_registry.py` | 427 | Yes | Tool metadata cache, Mongo access, analytics, Redis invalidation hooks, and legacy time handling are together. | Extract analytics updater and distributed invalidation adapter; fix timezone-aware datetimes. | Safe with registry/cache invalidation tests. |
| MCP: `mcp_server/tools/__init__.py` | 18 | No | No major mix flagged in this audit. | None. | N/A |
| MCP: `mcp_server/tools/tool_gateway.py` | 192 | No | No major mix flagged in this audit. | None. | N/A |
| MCP: `scripts/create_vector_index.py` | 183 | No | No major mix flagged in this audit. | None. | N/A |
| MCP: `scripts/list_tools.py` | 101 | No | No major mix flagged in this audit. | None. | N/A |
| MCP: `scripts/seed_tools.py` | 1306 | Yes | Tool catalog data, seed/update logic, database guardrails, indexes, and validation are embedded in one Python script. | Move tool catalog definitions to versioned YAML/JSON and keep seed_tools.py as a small loader/validator/seeder. | Safe if seed idempotency tests and catalog diff tests are added first. |
| MCP: `tests/__init__.py` | 1 | No | No major mix flagged in this audit. | None. | N/A |
| MCP: `tests/api/test_internal_routes.py` | 42 | No | No major mix flagged in this audit. | None. | N/A |
| MCP: `tests/executor/__init__.py` | 1 | No | No major mix flagged in this audit. | None. | N/A |
| MCP: `tests/executor/test_client_resolver.py` | 75 | No | No major mix flagged in this audit. | None. | N/A |
| MCP: `tests/executor/test_document_search.py` | 307 | Yes | Test file covers multiple search scenarios and fixtures. | Split by scope behavior/search strategy if it keeps growing. | Safe test-only change. |
| MCP: `tests/executor/test_llm_client.py` | 47 | No | No major mix flagged in this audit. | None. | N/A |
| MCP: `tests/executor/test_native_executor.py` | 199 | No | No major mix flagged in this audit. | None. | N/A |
| MCP: `tests/executor/test_template_executor.py` | 243 | No | No major mix flagged in this audit. | None. | N/A |
| MCP: `tests/executor/test_template_executor_sources.py` | 21 | No | No major mix flagged in this audit. | None. | N/A |
| MCP: `tests/registry/test_tool_registry_cache.py` | 51 | No | No major mix flagged in this audit. | None. | N/A |
| MCP: `tests/test_create_vector_index_config.py` | 36 | No | No major mix flagged in this audit. | None. | N/A |
| MCP: `tests/test_seed_tools_database_ownership.py` | 35 | No | No major mix flagged in this audit. | None. | N/A |

## Part B: Layering & Import Boundary Audit

High-level result: no CE -> MCP Python imports, no MCP -> CE Python imports, and no package import cycles were found. The violations below are narrower boundary, config, mutability, or production-posture concerns.

| File | Line | Violation Type | Current | Should Be |
|---|---:|---|---|---|
| om-insights-context-engine/context_engine/cache/dedup/cache_interceptor.py | 43, 69 | Concrete dependency type | `CacheInterceptor` imports/types wrapped service as concrete `ContextEngineService`. | Introduce a small service protocol/callable interface for `process_request`; keep concrete import in DI only. |
| om-insights-context-engine/context_engine/config/cors.py | 14-25 | Config/env boundary | CORS values are read from environment at module import and default to `*`. | Route CORS through config/container and reject wildcard origins in non-local environments. |
| om-insights-context-engine/context_engine/app.py | 173 | Production logging posture | `DevLoggingMiddleware` is enabled for every environment except `prod`/`production`, including `staging`. | Enable request/response body logging only for local/dev/test or make it explicit via a safe debug flag. |
| om-insights-context-engine/context_engine/grounding/default_guard.py | 15-22 | Domain-specific core heuristic | Core grounding patterns include `agreement`, `contract`, `clause`, and `policy`. | Move document-claim markers to YAML/tool metadata; keep only generic defaults in code. |
| om-insights-context-engine/context_engine/grounding/constraints.py | 18-55 | Domain-specific core heuristic | Constraint extraction includes business/legal entity suffixes and status terms in Python constants. | Move entity/status vocabulary to configurable pattern packs; keep extractor mechanics generic. |
| om-insights-context-engine/context_engine/fusion/context_needs_detector.py | 45-74 | Domain-specific classifier heuristics | Context-needs regexes include contract/agreement/invoice/project-like terms in core code. | Move query-intent vocabulary to config or metadata-driven detector settings. |
| om-insights-context-engine/context_engine/cache/tool/mcp_tool_cache.py | 85 | Hardcoded tool identity | Tool cache semantic policy uses `document_search` as a hardcoded semantic tool. | Prefer config/tool metadata for semantic-cache eligibility; keep only documented retrieval recovery exception hardcoded. |
| om-insights-mcp-servers/mcp_server/app.py | 155 | Hardcoded AWS scaling config | Mongo client pool sizes are hardcoded as `maxPoolSize=50`, `minPoolSize=5`. | Move pool sizes to config/env with ECS task-count guidance; consider lower `minPoolSize` for Fargate. |
| om-insights-mcp-servers/mcp_server/app.py | 186 | Horizontal-scaling cache invalidation | `init_tool_registry(_db)` omits Redis although `ToolRegistry` has Redis generation invalidation support. | Wire Redis into registry initialization or remove distributed invalidation claims; ensure multi-task stale cache behavior is tested. |
| om-insights-mcp-servers/mcp_server/api/internal_routes.py | 16-29 | Internal route authorization | Tool-cache invalidation endpoint has no explicit auth guard in application code. | Require internal service key/middleware or prove the route is private at infra level and document that proof. |
| om-insights-mcp-servers/mcp_server/executor/llm_client.py | 97-107 | Client lifecycle/config | OpenAI async HTTP client uses hardcoded 60s timeout and has no visible shutdown close path. | Make timeout config-driven and close provider clients during app lifespan shutdown. |
| om-insights-mcp-servers/mcp_server/executor/embeddings.py | 25-57 | Config boundary and mutable singleton clients | Embedding provider/model comes from env/code and global clients are kept at module scope. | Move embedding config to YAML/container and manage client lifecycle through the DI/lifespan boundary. |
| om-insights-mcp-servers/mcp_server/executor/handlers/core/document_search.py | 41 | Config boundary | Vector index name is read directly from `VECTOR_INDEX_NAME` env at module import. | Use MCP config/container for index name so deployments are explicit and testable. |
| om-insights-mcp-servers/mcp_server/executor/resolvers/auto_document_resolver.py | 104-134, 464-487 | Domain-specific resolver logic | Auto resolver has hardcoded business/legal document patterns and alias rules. | Move patterns to tool metadata/config and keep resolver scoring generic. |
| om-insights-mcp-servers/scripts/seed_tools.py | 141+ | Catalog-as-code bloat | Tool catalog data and seed execution logic live in a 1,306-line Python script. | Move catalog records to versioned YAML/JSON and keep Python as validator/seeder. |
| om-insights-mcp-servers/mcp_server/registry/tool_registry.py | 50, 65, 294, 386 | Time handling known debt | `datetime.utcnow()` remains in registry code. | Use `datetime.now(timezone.utc)` consistently. |
| om-insights-mcp-servers/mcp_server/registry/tool_registry.py | 274-313 | Atomicity/idempotency | Tool analytics update increments and then recomputes success rate from a read path. | Use a single aggregation/pipeline update or store raw counters only and compute rate on read. |

Additional boundary notes:
- CE service/phases do not import MCP concrete code; MCP does not import CE concrete code.
- CE module-level mutables found in the scan are mostly constants/config tables. Prefer tuples/frozensets for new constants, but no request-scoped mutable module state was found in CE core paths.
- MCP intentionally keeps app-level singletons for FastAPI/FastMCP lifespan. That is acceptable under the steering compromise, but new mutable singletons should be avoided unless startup-owned and documented.

## Part C: DI Container & Wiring Audit

### Context Engine

| Area | Finding | Risk | Recommendation |
|---|---|---|---|
| Provider lifetimes | Core infra, phases, cache, grounding, evaluation, and service are mostly `Singleton` providers. This matches long-lived Lambda/container process reuse. | Low | Keep stateful singletons stateless or instance-local. Use Factory only for per-request state. |
| Protocol bindings | Service and phases use protocols from `core/interfaces.py` and `core/phases.py`. Grounding/evaluation components follow the same pattern. | Low | Maintain the rule that concrete imports stay in the container root. |
| Concrete type leak | `CacheInterceptor` wraps and types the concrete `ContextEngineService`. | Medium | Add a small `ContextEngineRequestProcessorProtocol` or equivalent service protocol. |
| Container size | `context_engine_container.py` is 426 lines and `core_infra_container.py` is 429 lines. | Medium | Do not split immediately, but if another feature area is added, extract cache/grounding/phase provider helpers. |
| Shared hook wiring | A single shared `post_turn_hooks` provider feeds PostLLM and exact-cache hook paths. | Low | Keep this as the only hook wiring point. |
| Config guards | CE blocks Business Service DB ownership drift and local deterministic LLM in non-local envs. | Low | Keep startup tests around these guards. |

### MCP Server

| Area | Finding | Risk | Recommendation |
|---|---|---|---|
| Provider lifetimes | Executor dependencies are mostly `Singleton` with `Dependency` placeholders for DB/business DB/vector store. | Low | Provider lifetimes are reasonable; keep per-request execution state out of singleton objects. |
| Config loading | `executor_container.py` uses a module-level `_loaded_config` cache. | Medium | Acceptable today, but prefer one config provider owned by app lifespan/container for test override clarity. |
| Registry wiring | ToolRegistry supports Redis generation invalidation but app startup initializes it without Redis. | High | Wire Redis or document/force single-task behavior. This is the main horizontal-scaling gap. |
| LLM/embedding clients | LLM and embedding providers create client objects outside a fully managed lifecycle. | Medium | Centralize provider config and close async clients during lifespan shutdown. |
| Container size | ExecutorContainer is still reviewable. The bigger complexity is in large executor/handler files, not the container. | Low | Focus refactors on `document_search`, `seed_tools`, and provider clients first. |

## Part D: Config & Secrets Audit

| Service | Finding | Severity | Recommendation |
|---|---|---|---|
| CE | Main CE runtime settings are in YAML and loaded through DI, including grounding_guard, model tier timeouts, cache, MCP, PostLLM hook timeout, and DB ownership guards. | Good | Keep adding new CE behavior to YAML/container, not direct env reads. |
| CE | CORS settings still read env directly at module import with wildcard defaults. | P1/P2 | Make production CORS explicit and fail startup or warn loudly on wildcard in non-local env. |
| CE | API key guard now fails startup in non-local envs when `CE_API_KEY` is missing. | Good | Keep startup/config tests. |
| CE | `DevLoggingMiddleware` can run in staging because it only excludes `prod`/`production`. | P1 | Disable body logging outside local/dev/test unless explicitly enabled for a short debug session. |
| MCP | MCP DB ownership guards prefer `MCP_MONGODB_DATABASE` and prevent seeding Business Service DB unless explicitly allowed for tests. | Good | Keep seed/startup tests and document local env examples. |
| MCP | Embedding provider/model and vector index name are config-fragmented across env/module constants. | P1/P2 | Move to MCP YAML/container and make deployment overrides visible in one place. |
| MCP | No hardcoded API keys were found in current code paths; YAML still uses placeholders/empty defaults. | Good | Keep secrets in environment/Secrets Manager and avoid checked-in concrete secrets. |
| MCP | Mongo pool sizes are hardcoded in app lifespan. | P2 | Make pool sizing configurable for AWS task scaling. |

## Part E: Error Handling & Observability Audit

| Area | Current State | Risk | Recommendation |
|---|---|---|---|
| CE stage tracking | PreLLM, LLM, KB refinement, grounding guard, and PostLLM hook paths use tracker stages around major operations. | Low | Keep new async/IO work bracketed with `start_stage`/`end_stage` and stage metadata. |
| CE MCPClient detail | The PreLLM phase wraps MCP work as `tool_execution`, but internal discovery/selection/recovery steps are mostly not stage-visible. | Medium | Add lightweight substep timing in MCPClient summaries without injecting tracker directly into tool code. |
| CE fail-open paths | Redis/Mongo/MCP/cache boundaries broadly fail open with warnings, matching steering rules. | Low | Keep failures tagged with `component`/`stage`; avoid silent broad catches. |
| Grounding guard | Guard errors fail open and attach `GROUNDING_GUARD_ERROR` warnings; eval payload includes evidence/guard metadata. | Low | Add capture policy before production dashboarding. |
| MCP structured logging | MCP uses `@log_operation`, `LogContext`, and sanitized input logging in core executor paths. | Low | Ensure request context is cleared after requests if shared logging uses contextvars. |
| MCP registry/invalidation | Internal cache invalidation logs cache layers, but distributed Redis layer is not wired in app startup. | High | Make invalidation behavior truthful and multi-task safe. |
| Broad exceptions | Broad `except Exception` is common but usually at IO/fallback boundaries. | Medium | When touching, narrow expected exceptions or add explicit log context: business_id, tool_name, trace_id/request_id. |

## Part F: Reusable Utils & Duplication

| Duplicate / Repeated Pattern | Seen In | Recommendation | Priority |
|---|---|---|---|
| Config value helpers and environment normalization | CE containers and MCP provider factories repeat nested config access, truthy parsing, and local-environment checks. | Create small config utility helpers per service; do not create a cross-repo package yet. | P2 |
| Scope normalization for document_id/document_ids/project_id | CE cache signatures, CE grounding evidence, MCP document search, MCP resolver logic. | Standardize helper names and behavior inside each service; add contract tests for list vs comma-string handling. | P2 |
| Token/evidence truncation and text caps | CE prompt builder, MCP artifact budgeting, grounding evidence caps, eval event excerpts. | Introduce local text-budget helpers so every cap is explicit and logged. | P2 |
| Safe log payload redaction | CE telemetry, MCP tool executor, MCP document search. | Align redaction helpers around hashing long query/text fields and never logging raw evidence in app logs. | P2 |
| Tool category/provides interpretation | CE mode deriver, MCP seed tools, MCP registry metadata. | Define one metadata contract in playbook/schema and validate seed catalog against it. | P1/P2 |
| Datetime handling | MCP registry and seed scripts still use `utcnow`. | Use timezone-aware UTC helpers consistently. | P2 |

## Part G: Protocol & Interface Completeness

### Context Engine

| Check | Result | Recommendation |
|---|---|---|
| Every injectable component has a protocol? | Mostly yes. Phases use `core/phases.py`; loaders/builders/MCP/cache/grounding/eval/model selector use `core/interfaces.py`. | Keep protocols in the core files; do not import concrete classes into service/phases. |
| Concrete classes in type hints outside DI? | One notable gap: `CacheInterceptor` types wrapped service as concrete `ContextEngineService`. | Add service protocol as P2 or next cache touch. |
| Protocols defined but never implemented? | No obvious dead protocol surfaced in the targeted scan; `SimilarityEvaluatorProtocol`, grounding/eval protocols, model selector, loader/builder protocols all have concrete implementations. | Re-run protocol implementation grep before deleting any protocol. |
| Interface pressure | `core/interfaces.py` is 351 lines but still useful as one protocol map. | Do not split until it becomes hard to navigate; current centralization helps enforce CE law. |

### MCP Server

| Check | Result | Recommendation |
|---|---|---|
| Executors/resolvers/handlers have protocols? | Core executor/resolver/handler abstractions exist and are used by registries. | Keep handler/resolver contracts stable before splitting document_search/auto resolver. |
| Missing protocols that would improve tests? | ToolRegistry, embedding provider, and distributed cache invalidation are concrete/lifespan-owned. | Add small protocols only when extracting registry invalidation or embedding provider lifecycle. |
| Concrete class dependencies in app/container? | Composition-root concrete imports are acceptable. App-level singleton registry is the main special case. | Keep concrete imports out of handlers/executors unless they are local implementation details. |
| Cross-service contracts | MCP reads Business Service documents/chunks directly and owns MCP tool catalog/execution DB. This is documented in playbook. | Keep project/document-scope contract tests across CE injection -> LangChain schema -> MCP handler. |

## Prioritized Action List

### P1: Must Fix for Code Health / Production Readiness

| Item | Why It Matters | Files | Estimated Effort |
|---|---|---|---:|
| Decompose CE `MCPClient` into coordinator + focused collaborators | This is the highest-risk CE maintainability file. Project-scoped querying, new tool policy, artifact flows, and retrieval recovery all land here today. | `context_engine/client/mcp/client.py` | 2-3 days |
| Wire/protect MCP distributed tool registry invalidation | Multiple MCP tasks can serve stale tool definitions if registry invalidation is only local memory; internal invalidation route also needs auth/private proof. | `mcp_server/app.py`, `mcp_server/registry/tool_registry.py`, `mcp_server/api/internal_routes.py` | 1 day |
| Centralize MCP retrieval provider config and client lifecycle | Embedding/vector config affects retrieval correctness and AWS stability; global clients and env/module constants make drift likely. | `mcp_server/executor/embeddings.py`, `mcp_server/executor/handlers/core/document_search.py`, `mcp_server/executor/llm_client.py`, container config | 1-1.5 days |
| Harden CE non-local CORS and body logging | Wildcard CORS and body logging in staging/prod-like envs can leak sensitive document/query data or permit unexpected browser origins. | `context_engine/config/cors.py`, `context_engine/app.py`, config/tests | 0.5 day |
| Extract MCP seed catalog data out of Python | New tools/verticals will keep bloating `seed_tools.py`; catalog data should be reviewable, diffable, and schema-validated. | `scripts/seed_tools.py`, new catalog files/tests | 1-2 days |

### P2: Fix on Touch

- Split MCP `document_search.py` into scope resolver, strategy runner, and result formatter once project-scoped retrieval changes land.
- Move CE grounding/default guard claim patterns and constraint vocabularies to config or pattern packs.
- Move MCP auto-document resolver domain patterns to metadata/config and add resolver golden cases first.
- Add production eval event capture policy: `hash_only`/`excerpt`/`full`, sampling rate, retention, and access-control notes.
- Add service protocol for `CacheInterceptor` wrapped service dependency.
- Fix MCP `datetime.utcnow()` known debt and ToolRegistry analytics atomicity.
- Split CE KB refinement and SmartContextManager only when adding new refinement or ranking behavior.
- Extract config helper utilities locally in each service; avoid broad shared package until duplication appears in a third repo.

### P3: Nice to Have

- Freeze constant tables as tuples/frozensets where easy, especially in CE grounding/fusion modules.
- Split very large test files by behavior area for easier review.
- Add a generated file-size report to CI as advisory output, not a hard gate yet.
- Add more substep timing metadata inside CE MCP tool execution without coupling MCPClient to tracker internals.
- Clean domain-specific examples in MCP gateway descriptions when the seed catalog is externalized.

## Steering / Playbook Contradictions and Gaps

| Source Rule | Current Code State | Gap | Action |
|---|---|---|---|
| Protocol-first CE DI | Mostly followed. | `CacheInterceptor` concrete service hint is a small exception. | Add service protocol on cache touch. |
| Vertical/domain agnostic core | Core CE/MCP logic still has some legal/business vocabulary in heuristics. | Heuristics are not vertical branches, but they are core data leakage. | Move to config/metadata pattern packs. |
| Config through YAML/container | CE mostly follows; MCP embeddings/vector index still use env/module constants. | MCP retrieval config is less auditable than CE. | Move MCP retrieval config into YAML/container. |
| MCP singleton compromise | App/registry singletons exist. | Distributed invalidation not actually wired despite registry support. | Wire Redis or document single-task/private-only assumptions. |
| CE/MCP DB ownership | Guards and playbook now align: CE owns eval/summaries; MCP owns tools/executions. | No contradiction found in code anchors inspected. | Keep seed/startup tests and avoid generic `MONGODB_DATABASE` drift. |

## Closing Assessment

CE is structurally healthier than its line counts suggest: the pipeline architecture, protocols, cache contracts, grounding guard, and DI boundaries are largely in place. The main CE risk is concentrated complexity in `MCPClient` and a few large coordinator modules, not architectural drift.

MCP is reliable enough for current flows, but it has more scale-readiness debt: catalog data lives in Python, document search/resolver logic is large and domain-pattern-heavy, retrieval provider config is scattered, and registry invalidation is not yet horizontally safe. Those are the areas most likely to fail under new tools, multiple ECS tasks, or faster vertical expansion.

The next high-ROI sequence is: harden MCP invalidation/config lifecycle, harden CE non-local exposure/logging, then refactor the two biggest growth choke points (`MCPClient` and `seed_tools.py`) with behavior-preserving tests.
