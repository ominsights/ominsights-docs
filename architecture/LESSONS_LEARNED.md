# Lessons Learned

Durable cross-service engineering lessons observed during OmInsights development. These are active guidance, not a work queue.

## How To Capture A Lesson

Capture only repeatable lessons, not incident diaries. A good entry explains the
pattern that can happen again, the source-of-truth boundary it protects, and the
rule future agents should apply.

Use this document for durable cross-service mental models. Use service playbooks
for binding implementation law, operations docs for release hardening, QA docs
for historical evidence, and package `__init__.py` docstrings for local package
breadcrumbs.

Monthly review loop:

- promote repeated incidents from QA notes into this file or a playbook
- remove stale lessons that no longer match runtime truth
- check whether recurring low-coverage branches need focused unit tests
- check whether agents keep asking the same boundary question
- keep source-of-truth links current after folder or service moves

## L-001: Don't trust metadata fields — verify with actual data
- Date: 2026-03-22
- Context: Assumed chunks were embedded with Titan (1024 dims) because `embedding_model` field said `amazon.titan-embed-text-v2:0`
- Reality: Actual vectors were 1536-dim (OpenAI). The pipeline hardcodes the config default as metadata regardless of which embedder ran.
- Rule: Always verify claims by checking actual data dimensions/values, not just metadata labels.

## L-002: Tools live in mcp-server database, not business-service
- Date: 2026-03-22
- Context: Business service tool-catalog endpoint was reading `tools` collection from its own database (`business-service`), which was empty. Fell back to hardcoded phantom tools.
- Reality: Tools are owned by MCP Server and live in `mcp-server` database. Business service needs cross-database read.
- Rule: Follow the data ownership model in ARCHITECTURE.md. When reading another service's data, use the correct database.

## L-003: Check if infrastructure is wired, not just built
- Date: 2026-03-23
- Context: SemanticCache, CacheInterceptor, and DI wiring all existed in the codebase. But `handler.py` called `context_engine_service()` directly, bypassing `cache_interceptor()`. The entire caching layer was dead code.
- Rule: When debugging "why isn't X working", trace the actual call path from entry point (handler/router) through to the component. Don't assume DI-registered components are actually used — check the handler.

## L-004: Cache scope matters — session vs business
- Date: 2026-03-23
- Context: SemanticCache was scoped by `session_id`. Frontend generates a new session on page refresh. So cache was effectively useless for returning users.
- Rule: For query caching, scope by `business_id` (the data owner), not `session_id` (ephemeral). Session-scoped caches only help within a single browser tab lifetime.

## L-005: Never mutate shared singleton state for per-request behavior
- Date: 2026-03-23
- Context: CacheInterceptor temporarily lowered `self.cache.similarity_threshold` from 0.92 to 0.7 during error fallback. SemanticCache is a DI singleton — concurrent requests see the mutated threshold and get false cache hits with wrong answers.
- Rule: Singletons must be stateless for per-request behavior. If you need a different threshold, pass it as a parameter to the method, never mutate instance state.

## L-006: Cache is optimization, not reliability — fail open, not degraded
- Date: 2026-03-23
- Context: Built an in-memory fallback cache and a "return stale answer on error" path. This created inconsistent cross-worker state and could return wrong answers to professionals making legal/financial decisions.
- Rule: For professional tools, wrong answers are worse than slow answers. If cache fails, skip it and hit the real service. Never return approximate/stale answers silently. In-memory fallbacks in multi-worker deployments create more problems than they solve.

## L-007: Don't over-engineer — build what's needed, not what's clever
- Date: 2026-03-23
- Context: Built an in-memory fallback cache, a health-check system, a degraded-response path with lowered thresholds, and double-SCAN eviction — all "just in case." Result: 6 bugs (including a P0), 400 extra lines, and a system harder to reason about. The simple version (Redis or nothing, errors propagate) was correct from the start.
- Rule: Before adding any "resilience" or "fallback" code, ask: (1) Does this actually happen in practice? (2) Is the fallback worse than the failure? (3) Am I adding complexity to handle a scenario I haven't seen? If the answer to any is yes, don't build it. Ship the simple thing. Add complexity only when production data proves you need it.

## L-008: Avoid O(n) operations on every request — use the right Redis data structure
- Date: 2026-03-23
- Context: `_evict_if_needed()` ran `SCAN` across all Redis keys on every cache write to count entries. At scale (50k keys), this adds 50-200ms per write.
- Rule: Use `ZCARD` on the LRU sorted set for O(1) size checks. Use Redis pipelines for batch operations instead of N individual round-trips. Pick the right data structure command for the job.

## L-009: Use existing infrastructure — don't add local dependencies for things you already pay for
- Date: 2026-03-26
- Context: SemanticCache used `sentence-transformers/all-MiniLM-L6-v2` for embeddings — a local model that needs downloading, takes memory, and broke in production because the tokenizer failed to load. Meanwhile, OpenAI API key was already in config and being used for everything else.
- Rule: Before adding a new dependency (especially ML models), check if an existing service already provides the capability. Local models add: download time, disk space, memory usage, version management, and failure modes (like the tokenizer bug). If you're already paying for an API that does the same thing, use it.

## L-010: Context Engine is vertical-agnostic — never hardcode domain knowledge
- Date: 2026-03-26
- Context: Tool selector prompt had hardcoded steps for "legal concepts → call legal_research" and "tax questions → call tax_advisor." This makes the Context Engine aware of specific verticals, which breaks the architecture. Adding a new vertical (healthcare, food_beverage) would require editing the prompt.
- Rule: The Context Engine should reason from tool descriptions (selection_hint, usage_examples), not from hardcoded vertical knowledge. The prompt should only encode structural rules (create vs analyze vs search). Vertical routing comes from the tool catalog, not the orchestration layer.

## L-011: Every fix must be safe for ALL code paths — not just the broken one
- Date: 2026-03-26
- Context: User flagged that fixes should never break what's already working in production. When fixing the `active_tools` path (no selection_message), the fix must also leave the existing LLM-selection path (has selection_message) completely untouched.
- Rule: Before writing a fix, enumerate ALL code paths through the function. Write the fix so it only activates for the broken path. Use `if not X` guards that fall through to existing logic, not restructured conditionals that change behavior for working paths. After writing, mentally trace each path and confirm: "Does the existing path produce the exact same output as before?"

## L-012: Don't over-engineer — simple guard clause > architectural refactor
- Date: 2026-03-26
- Context: The message_builder fix could have been a refactor of the entire assembly logic, adding a new protocol, or restructuring the conditional tree. Instead, a single `if not tool_selection_message` guard inside the existing `if tool_result_messages` block was sufficient.
- Rule: When fixing a bug, the smallest correct change wins. Don't restructure working code to accommodate a fix. Add a guard clause, not a new abstraction. If the fix is more than ~10 lines, question whether you're solving the right problem.

## L-013: Silent data drops are the worst bugs — always trace data through the full pipeline
- Date: 2026-03-26
- Context: Tool results (7,500 chars of document content) were silently dropped in message_builder because a conditional didn't account for `selection_message=None`. No error, no log, no crash. The LLM just got empty context and hallucinated a template. Took full pipeline tracing to find.
- Rule: When debugging "AI gives wrong/generic answers", don't start at the LLM — start at the data. Trace the actual content from source (MongoDB chunks) → tool result → ToolMessage → message assembly → LLM input. Check message_count at each stage. If data enters a function but doesn't exit, you found the bug.


## L-014: Validation should be confidence-based, not binary
- Date: 2026-04-23
- Context: KB refinement validation was binary — any missing fact rejected the entire refinement. This was too strict; minor reformatting of facts (e.g., "$500,000" → "$500K") would fail validation even though the meaning was preserved.
- Fix: Implemented confidence scoring (0.0-1.0) based on fact preservation ratio. Refinement accepted if confidence ≥ 0.85 AND no critical facts (amounts/dates) missing. This allows minor variations while still catching significant fact drops.
- Rule: When validating transformations, use confidence thresholds rather than binary pass/fail. Define what "critical" means (amounts, dates) vs "important" (entities, references) and weight accordingly.

## L-015: Trace fields should be exposed in the response, not just logged
- Date: 2026-04-23
- Context: KB refinement logged detailed metrics to the tracker (template coverage, validation confidence, missing fields) but these weren't exposed in the `context_strategy` response. Frontend/observability couldn't see refinement success rates.
- Fix: Added KB refinement fields to `ContextStrategyActual` model and populated them in `ContextEngineService` after refinement phase completes.
- Rule: If a metric is worth logging, it's worth exposing in the response trace. The `context_strategy` flight recorder should capture all execution decisions, not just planning decisions.

## L-016: Severity must match the product phase and failure economics
- Date: 2026-04-29
- Context: Custom-tool publish cache invalidation was initially reviewed as needing durable retry/outbox/cache-version infrastructure. The sharper P0A question was whether a bounded MCP registry stale window was acceptable for low-frequency custom-tool CRUD.
- Fix: Implemented the proportional control now: two invalidation attempts, structured warning logs, and TTL fallback. Deferred durable invalidation to backlog with a clear trigger.
- Rule: Do not turn every theoretical consistency gap into infrastructure work. First define the product contract, stale window, frequency, and consequence. Build the smallest control that satisfies today's contract; backlog heavier machinery with an explicit trigger.

## L-017: Mutation success must be replay-safe
- Date: 2026-04-29
- Context: Replaying `publish_draft()` after a browser double-submit, Lambda retry, or lost response could create false name conflicts or re-version an edit draft for the same logical action.
- Fix: Added an already-published guard that returns the existing published tool for the draft instead of recompiling or republishing.
- Rule: Any create/publish/enable/delete path that can be retried must define what happens after the first success. Prefer idempotent operation keys or finalized-state short-circuits before returning success to the caller.

## L-018: Best-effort invalidation still needs an explicit contract
- Date: 2026-04-29
- Context: Business Service wrote custom tools into `mcp-server.tools` and then best-effort invalidated MCP cache. A failed invalidation meant the database was correct but discovery could stay stale until cache TTL expired.
- Fix: Added bounded retry and logs that include `business_id`, `tool_id`, `action`, `attempts`, and error. Backlogged durable invalidation for higher-volume workflows.
- Rule: Cache invalidation can be best-effort only when the stale window is acceptable and observable. If freshness is user-visible and immediate, use durable retry, cache versions, or a pending state instead of a warning-only path.

## L-019: Fix shared behavior at the owning boundary
- Date: 2026-04-29
- Context: Custom-tool behavior is reachable through both FastAPI routes and Lambda handlers. Route-local fixes risk making one shell correct while the other stays broken.
- Fix: Put idempotency and invalidation behavior in `CustomToolService`, so both route shells inherit it.
- Rule: When a behavior exists behind multiple transports, fix it in the service/repository boundary that owns the use case. Route and handler code should adapt transport details, not carry divergent business logic.

## L-020: Blocked integration tests still require targeted proof
- Date: 2026-04-29
- Context: Business Service integration tests were blocked by missing local MongoDB, but the custom-tool fix still needed verification.
- Fix: Added focused service tests with fake repositories to prove publish replay and invalidation retry behavior, while separately recording the need for a full custom-tools E2E harness.
- Rule: If full integration verification is blocked, do not stop at "could not test." Add the smallest focused test that proves the changed contract, and explicitly name the remaining end-to-end gap.

## L-021: Policy belongs in metadata, not names
- Date: 2026-04-29
- Context: CE filtered custom tools through both `selection_visibility` and a `custom_` name-prefix guard. The prefix guard was safe in the short term, but it would permanently block future high-quality custom or external tools from becoming auto-selectable.
- Rule: Use explicit metadata fields for runtime policy. Naming conventions can help humans, but must not be the only enforcement mechanism for selection, auth, artifact scheduling, or routing.

## L-022: Input schema fields can trigger runtime behavior
- Date: 2026-04-29
- Context: Request-only custom tools still exposed document-oriented fields in `input_schema`. MCP resolvers saw those fields as permission to resolve document context, risking cross-contamination and unnecessary latency.
- Rule: Treat schemas as executable contracts. Only expose fields a capability genuinely consumes, and test that unrelated resolvers/adapters do not fire.

## L-023: Assert intended execution, not just HTTP success
- Date: 2026-04-29
- Context: A custom-tool query returned HTTP 200 with a plausible answer, but `tools_used` was empty and `tool_calls_count` was zero because MCP discovery had timed out. The product looked fine while the selected capability did not run.
- Rule: Integration tests for tools, workflows, caches, retrieval, and persistence must assert stage actuals and response metadata, not just status code and answer text.

## L-024: Observability must report effects, not attempted paths
- Date: 2026-04-29
- Context: MCP resolver telemetry reported `auto_document` as applied even when no document context was produced. This made logs look correct while hiding the actual boundary behavior.
- Rule: Logs and traces should record only completed effects unless explicitly labelled as attempts. False-positive observability is a production debugging trap.

## L-025: Persistent transports need restart-path tests
- Date: 2026-04-29
- Context: After MCP restarted, CE held a stale persistent MCP session. The first explicit tool request could time out in discovery and degrade into a plain LLM answer unless CE reset and retried.
- Rule: Any long-lived HTTP/SSE/MCP/WebSocket client must have reconnect or bounded retry behavior, and release tests should include service restart or stale-session chaos checks.

## L-026: Validate every user-editable text surface
- Date: 2026-04-29
- Context: Custom-tool validation initially covered main prompt fields but not all auxiliary authoring surfaces such as usage examples. Prompt injection and secret-like text can hide anywhere users can type.
- Rule: Validation must cover names, descriptions, examples, hints, instructions, system prompts, output guidance, labels, and future connection metadata.

## L-027: Backend availability is not product completeness
- Date: 2026-05-09
- Context: Legal readiness packets existed in the backend before the lawyer-facing action and packet rendering were complete. The feature looked "built" from an API view but was not complete as a user workflow.
- Rule: A workflow is not done until the user can discover it, trigger it, understand the result, recover from errors, and repeat it without special knowledge. Backend endpoints are necessary, not sufficient.

## L-028: Empty state and error state must never collapse into one another
- Date: 2026-05-09
- Context: Browser QA found document/project data-load failures that rendered like legitimate empty states. Users would believe their data disappeared.
- Rule: Any data surface with remote loading needs distinct loading, empty, error, and retry states. Empty means the request succeeded and returned zero records; error means the truth is unknown.

## L-029: Billing and plan state transitions must be idempotent
- Date: 2026-05-09
- Context: Payment replay QA found a captured-payment webhook could dedupe payment/invoice records while still re-running subscription activation and shifting renewal dates.
- Rule: Money-path handlers must be idempotent at every side effect, not only at the first database insert. Replay should produce the same subscription period, invoice state, and entitlement result.

## L-030: Entitlement resource counts must match product semantics
- Date: 2026-05-09
- Context: Active matter limits initially counted all created matters instead of only active-slot statuses. Archived/disposed matters could consume paid plan capacity incorrectly.
- Rule: Quota counters must count the product resource being sold, not the table rows that happen to exist. Define countable states explicitly and test over-limit, archive, downgrade, and renewal paths.

## L-031: Scope contracts must be enforced at the retrieval layer
- Date: 2026-05-09
- Context: Pre-CE review closed the matter-linked document-scope gap by making MCP `document_search` declare and enforce exact `document_ids`. A documented BS scope contract was not enough until MCP enforced it.
- Rule: For retrieval, UI/BS/CE intent is not a hard boundary unless the lowest retrieval layer enforces it. Document/project/matter scopes must survive into the query filter and be visible in response metadata.

## L-032: Trust surfaces must distinguish facts from changes
- Date: 2026-05-09
- Context: Legal CNR import created `next_date_seen` and `orders_seen` change signals for baseline provider facts. The UI then showed "recent court activity" for a disposed case with an old next date and final order, implying new activity when nothing changed.
- Rule: In trust-sensitive workflows, do not label observed baseline facts as alerts, changes, activity, or signals. Facts belong in matter/timeline/order state; change signals require comparison against prior known state. No information is better than misleading information.

## L-033: Classifier helpers must share precedence, not only keywords
- Date: 2026-05-12
- Context: Legal case-status normalization correctly treated `STAY REJECTED` as active, but a separate disposed-status helper still matched the word `rejected` and could suppress the next hearing date during provider import.
- Rule: When one semantic rule has multiple helper consumers, test the shared precedence and each side-effect path. Negated phrases must be handled before broad keywords, and a helper that drives persistence side effects needs the same test coverage as the public classifier.

## L-034: Hard bugs should leave durable breadcrumbs
- Date: 2026-05-31
- Context: Ask AI session hardening, MCP/CE/BS unit-suite cleanup, and production-readiness reviews repeatedly exposed the same meta-risk: a bug can be fixed locally while the next agent remains confused about ownership, source of truth, or verification expectations.
- Rule: After a hard review or production-facing bug fix, document the general lesson at the right layer. Use package `__init__.py` breadcrumbs for local ownership, `ominsights-docs/architecture/` for durable mental models, operations docs for release gates, and playbooks for binding implementation law. The document should say what boundary owns the truth and what proof closes the risk.
