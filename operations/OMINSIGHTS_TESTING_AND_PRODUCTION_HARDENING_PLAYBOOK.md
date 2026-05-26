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

## Confidence Suites

Confidence suites are request-triggered deep QA gates, not default test jobs.
They should run only for a named feature sweep, pre-launch signoff, or an
explicit user request to prove a product path end to end.

Rules:

- Do not add confidence suites to routine `npm test`, service unit tests, or
  fast PR checks unless a human explicitly asks for that release gate.
- Do not mock, stub, intercept, or fake external calls inside a confidence
  suite. Unit tests may mock; confidence suites must exercise production code.
- The reusable framework belongs under `tests/confidence/framework`; feature
  facts belong under `tests/confidence/suites/<feature>`.
- Every suite must keep its own cleanup rules, seeds, Mongo proof readers, and
  run-state config. Framework code must stay feature-neutral.
- Every suite must write evidence and a checkpoint report so failed runs are
  inspectable without rerunning the browser flow.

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
