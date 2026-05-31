# OmInsights Testing And Production Hardening Playbook

This is the cross-repo muscle-memory checklist for OmInsights agents and engineers.
It captures structural lessons that apply across Business Service, Context Engine,
MCP Server, OmInsights UI, File Processing, and future workflow or integration services.

Use it when a change touches runtime contracts, cross-service behavior, persistence,
tool execution, caching, auth, external integrations, or release signoff.

## Core Rules

1. **Metadata is runtime contract, not decoration.**
   If a field drives selection, routing, permissions, artifact scheduling, cache behavior, or UI rendering, treat it as executable contract. Validate it, seed it, expose it consistently, and test its effects.

2. **Prefer explicit metadata over naming conventions.**
   Do not encode policy through prefixes such as `custom_`, suffixes, collection names, or display labels. Use fields such as `selection_visibility`, `contract_role`, `side_effect`, `requires`, and `provides`.

3. **Schema fields create runtime behavior.**
   Input schemas are not only UI forms. Resolvers, validators, prompt builders, and external adapters may infer behavior from schema fields. Expose only fields the tool or operation genuinely consumes.

4. **Safe defaults beat optimistic defaults.**
   Unknown or user-authored capabilities should default to disabled, explicit-only, read-oriented, non-provider, tenant-scoped, and low-privilege until validation proves otherwise.

5. **A successful request is not proof the intended capability ran.**
   For tool, workflow, cache, retrieval, or persistence changes, assert the actual stage facts: selected tool, executed tool count, sink write, cache tier, source/citation propagation, or produced artifact.

6. **Observe effects, not attempts.**
   Logs and telemetry must report what actually changed or was produced, not merely which code path was attempted. False-positive observability is worse than missing observability because it misleads future debugging.

7. **Every user-editable text surface is an input boundary.**
   Prompt injection, secret-like text, and unsafe override instructions can live in names, descriptions, examples, hints, user instructions, system prompts, output guidance, or future connection labels. Validate all of them.

8. **Config must work from the deployment loading path.**
   Do not rely on a shell session that manually sourced `.env`. Test cold-start Settings/container resolution from the same config source the service actually uses.

9. **Persistent transports need restart tests.**
   Long-lived HTTP/SSE/MCP/WebSocket clients can become stale after the other service restarts. A release check should prove reconnect or bounded retry behavior under process churn.

10. **Derived artifacts need versions.**
    If a published runtime object is compiled from authoring input, increment version on successful publish/update. Do not leave consumers unable to tell which contract is active.

11. **Sink verification is mandatory for async work.**
    A route returning 200 is not enough. Prove the expected collection, queue, object store, cache, or telemetry sink contains the write in the target environment.

12. **Use non-reload servers for final verification when possible.**
    Auto-reload is useful while editing, but it can introduce restart noise during integration and chaos tests. Final signoff should use stable service processes or explicitly account for reload behavior.

## Post-Implementation Quality Gate

Every non-trivial implementation must pass four distinct checks before signoff:

1. Inspect Mode
2. Review Mode
3. Verify Mode
4. Document The Learning

This gate exists because local green tests prove only that the code behaved
under the paths the tests already imagined. Production punishes gaps around
async timing, retries, stale state, partial writes, provider drift, and unclear
ownership. A solved problem should also leave the next developer or agent less
confused than before.

### Inspect Mode

After implementation, inspect the changed area as if production will punish the
weakest assumption. This is a failure-surface read, not a style pass.

Look for:

- hidden P0/P1 bugs
- async race conditions
- idempotency gaps
- stale jobs, locks, sessions, callbacks, or warm-process state
- wrong timeout budgets across caller, callee, queue, and UI expectations
- missing metadata that drives routing, selection, persistence, evidence, UI, or cache behavior
- dead branches, dead folders, stale test paths, and unreachable fallback code
- god files that hide separate product boundaries
- cross-service leaks or imports that bypass the intended owner
- bad fallback behavior that silently turns scoped work into broad work
- route success without sink proof for async or persistence work
- stale cache windows without explicit product acceptance, logging, or invalidation
- schema recovery that loses recovery metadata or masks invalid data as success
- queue grouping or batching that can drop, reorder, or duplicate work
- record-context or session cache reuse without safety checks for freshness-sensitive questions

Inspect Mode should produce one of three outcomes:

- **No blocker found:** proceed to Review Mode.
- **Scoped defect found:** fix it now, add focused tests, and rerun Inspect Mode for the touched path.
- **Wider debt found:** record the trigger and next-on-touch boundary, then proceed only if it is not a current release risk.

### Review Mode

Review Mode asks whether the implementation is actually production-ready, not
only locally passing. Use these eight lenses every time a change is broader than
a trivial typo:

1. **Plan alignment:** Did the code match the locked intent? Look for missing pieces, scope creep, silent deviations, and backwards-compatibility ballast that the product phase does not need.
2. **Correctness and edge cases:** Check null paths, retries, duplicate submits, deleted resources, partial writes, timeout behavior, stale clients, race conditions, idempotency, and error envelopes.
3. **Storage and performance:** Check unbounded queries, N+1 paths, index needs, cache bloat, Mongo document growth, queue fanout, large payloads, and repeated expensive provider or LLM calls.
4. **Playbook compliance:** Check service ownership, folder structure, naming, route -> service -> repository -> adapter flow, timestamp rules, no vertical bleed into core, and no stale docs treated as runtime truth.
5. **Product quality:** Check what the user sees, especially lawyer trust. No ghost chats, invented legal state, false success, confusing stale context, hidden background magic, or raw provider/internal errors.
6. **Over-engineering or too tight:** Check whether the fix adds infrastructure, fallback layers, abstractions, or compatibility branches that are not needed yet, and whether it will break on real but messy data.
7. **Provider reality:** Check real provider response shapes, rate limits, pending states, missing fields, duplicate records, non-deterministic order, and whether the code invents facts not present in provider data.
8. **Future maintainability:** Check whether the next developer can understand the boundary without reading a god file, whether fakes/builders tell the product story, and whether future service splits remain possible.

Review Mode should lead with actionable production risks. Do not dilute P0/P1
findings with style commentary. If no actionable issues remain, say so and name
the residual test or integration gaps honestly.

### Verify Mode

Verify Mode is command and evidence based. Do not sign off from vibes.

Run the narrowest reliable command set that proves the affected product
boundary, then run the service gate when proportional.

Common checks:

- `git diff --check`
- grep or `rg` cleanup checks for dead names, old paths, placeholder folders, TODO-only stubs, skipped tests, and stale import roots
- unit tests for the touched boundary
- coverage or hygiene gates when the repo has them
- app/load verification for service entrypoints
- production build for UI changes
- `ruff check .` for Python repos
- `python -m py_compile <entrypoint>` when a repo lacks a stronger app-load gate

Service checks:

- **OmInsights UI:** production build, targeted component/service tests where present, boundary checks, and browser verification for visible UI behavior.
- **Business Service:** focused unit tests, `make check`, `make test-coverage` when available, `make verify`, and route/service/repository boundary checks.
- **Context Engine:** focused unit tests for the changed pipeline or adapter boundary, coverage/hygiene gates when available, app/load or documented verify command, and CE-to-MCP contract checks when tools are involved.
- **MCP Server:** focused unit tests for catalog, resolver, retrieval, template, or tool execution boundaries, tool contract checks, seed parity checks when definitions changed, and no real provider/network calls in unit tests.
- **File Processing:** parser/chunker/provider focused tests, app/load or compile checks, idempotency and sink-write tests for async processing, and cleanup checks for local/prod path drift.
- **Shared Layer:** targeted tests for generic primitives, `ruff check .`, and import-boundary checks proving no service-specific behavior leaked into shared code.

If full verification is blocked, do not call the change release-verified. State
exactly what was verified, what was not, why it was blocked, and what command or
environment would close the gap.

### Document The Learning

After Inspect, Review, and Verify, capture the durable mental model. Do this
only for lessons that will help the next engineer avoid a repeated mistake,
understand a boundary faster, or know where truth lives. Do not turn every small
bug into a document.

Document these when they are discovered:

- **Package breadcrumbs:** When a package boundary is easy to misunderstand,
  add or update a short package `__init__.py` docstring. It should explain what
  the package owns, what it must not import, and which neighboring package owns
  the adjacent concern. Keep it side-effect free.
- **Architecture docs:** Put durable cross-service mental models under
  `ominsights-docs/architecture/` or the narrower repo-owned doc folder listed
  in `ominsights-docs/README.md`. Do not create architecture notes in service
  repo roots.
- **Risk and future corpus-learning notes:** When the lesson is a recurring
  production risk, add it to `ominsights-docs/architecture/LESSONS_LEARNED.md`,
  the relevant playbook debt registry, or a current-state doc. Record the
  trigger, source-of-truth boundary, future fix condition, and verification
  command that would prove the lesson.
- **Monthly review loops:** Once a month, review recent hard bugs, skipped
  verification, stale docs, low-coverage critical branches, and repeated agent
  confusion. Promote repeated patterns into playbooks and delete or archive
  stale notes that no longer reflect runtime truth.
- **Exact source-of-truth boundaries:** If a change reveals confusion about
  ownership, explicitly state the boundary. Examples: UI chooses user intent,
  Business Service owns trusted business state and auth, Context Engine owns
  orchestration and prompt/tool planning, MCP owns executable tools and
  retrieval enforcement, File Processing owns parsing/chunking/embedding, and
  `ominsights-shared` owns only stable domain-neutral primitives.

Use this placement rule:

| Learning type | Put it here |
|---|---|
| Binding implementation law | `.ai-playbooks/` after explicit approval |
| Engineering standards | `.kiro/steering/` when it is a stable standard |
| Durable cross-service mental model | `ominsights-docs/architecture/` |
| Production hardening or release lesson | `ominsights-docs/operations/` |
| CE/MCP runtime or tool lesson | `ominsights-docs/ce-mcp/` |
| File-processing runtime truth | `ominsights-docs/document-processing/` |
| QA lessons and integration-test design inputs | `ominsights-docs/qa/` |
| Local package orientation | package `__init__.py` docstring |

The unspoken rule: docs are not evidence by themselves. Code and runtime proof
still win. Documentation exists to preserve the reasoning, ownership, and
verification path after the fix is merged.

## Pre-Launch Targeted Stability Sweep

Use this as the pre-launch QA gate. This is intentionally not a full
pattern-compliance sweep. The goal is to catch what a real user or founder would
hit during controlled beta, fix those blockers, and avoid spending launch energy
on internal code aesthetics that do not change the user journey.

Run this sweep before controlled paid/beta launch:

- Boot every service with documented example values filled in from safe local
  credentials. The authoritative tracked examples are service `.env.example`
  files for standalone/CI reference and root `.env.example` for the
  multi-service launcher.
- Hit every user-facing endpoint and verify no unexpected 500s.
- Run the full user journey: register, create business, create Legal matter,
  import CNR, link documents, ask AI, generate readiness packet, view
  subscription, and attempt checkout.
- Verify every page loads at mobile and desktop viewport sizes.
- Verify every navigation link goes to the intended route.
- Verify error states show helpful product messages, not stack traces, raw
  exceptions, provider payloads, or secret-like values.
- Run the focused Business Mode and Legal test suites and record the current
  passing count in the QA report; do not rely on historical counts.
- Run the Angular production build.
- Fix anything that breaks during the journey before launch signoff.

Do not turn this gate into a full pattern-compliance sweep:

- Do not read every file only to check whether it follows an LLD.
- Do not refactor working code for style.
- Do not split long files only because they are long.
- Do not add indexes for queries that do not exist yet.
- Do not fix internal naming inconsistencies that do not affect runtime,
  operators, users, security, or launch verification.

After this sweep passes, ship controlled beta and let Fix-on-Touch handle the
remaining internal cleanup as Phase 3 work touches those files.

## Real Workflow QA Suites

Real workflow QA suites are request-triggered deep gates, not default test jobs.
Design them only for a named feature sweep, pre-launch signoff, or an explicit
user request to prove a product path end to end.

Rules:

- Do not add real workflow suites to routine `npm test`, service unit tests, or
  fast PR checks unless a human explicitly asks for that release gate.
- Do not mock, stub, intercept, or fake external calls inside a real workflow
  suite. Unit tests may mock; real workflow suites must exercise production
  code.
- Do not create a framework folder before the suite design is approved. First
  define product path, live dependencies, cost guard, cleanup strategy, storage
  proofs, and pass/fail assertions.
- Every suite must keep its own cleanup rules, seeds, proof readers, and
  run-state config. Shared framework code must stay feature-neutral.
- Every suite must write one concise report so failed runs are inspectable
  without rerunning the browser flow.

## Capability And Tool Release Checks

When a change affects tools, custom tools, external capabilities, workflows, or any user-selectable execution primitive, run checks that prove:

- incomplete or weak authoring input is blocked before publish/enable
- valid input publishes into the runtime catalog with all required metadata
- runtime defaults are safe (`explicit_only` or equivalent where appropriate)
- disabled capabilities do not appear in user pickers or discovery
- enabled capabilities appear only for the owning tenant/business
- explicit invocation executes the selected capability, not a plain fallback
- response metadata shows the capability actually ran (`tools_used`, stage actuals, artifacts, or workflow step state)
- request-only capabilities do not trigger document/file/data resolvers
- document/data-backed capabilities only resolve scoped tenant-owned data
- caches and registries are invalidated after create/update/delete
- service restart or stale transport does not silently degrade execution
- cleanup leaves no test tenant data, drafts, or runtime objects behind

## Review Prompts

Ask these before final signoff:

- What policy is still encoded in names instead of metadata?
- What schema field could accidentally trigger a resolver or adapter?
- What user-editable string did validation not inspect?
- What path returns 200 even if the intended work did not happen?
- What telemetry could claim success even when no effect occurred?
- What stale cache, persistent session, or warm-process state survives a deploy?
- What config works locally only because the shell happened to be sourced?
- What async callback or background task appears wired but lacks sink proof?

## Non-Goals

This playbook should not become a bug diary. Add only generic patterns that help
future agents avoid entire classes of production failures.
