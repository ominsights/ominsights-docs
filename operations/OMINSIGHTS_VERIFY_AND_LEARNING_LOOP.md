# OmInsights Verify And Learning Loop

This note is the durable mental model for the final quality gate after an
implementation, cleanup, or testing-framework pass. It complements
[Testing And Production Hardening Playbook](./OMINSIGHTS_TESTING_AND_PRODUCTION_HARDENING_PLAYBOOK.md)
with the exact source-of-truth boundaries and evidence habits that should make
the next engineer or agent less confused.

Use this when a change has already passed local development and needs release
confidence. The core rule is simple: green tests are evidence, not proof. Verify
the changed boundary from several independent angles, then record the lesson
only if it prevents a repeat mistake.

## Source Of Truth Boundaries

| Layer | Owns | Must Not Own |
|---|---|---|
| OmInsights UI | User intent, visible state, typed Business Service requests, browser cache scoped by identity | Trusted retrieval scope, CE metadata, provider truth, durable AI session authority |
| Business Service | Auth, tenant/business identity, user-visible session persistence, trusted scope resolution, vertical APIs, query proxy contract | Prompt assembly, tool execution, raw provider inference outside owned vertical services |
| Context Engine | Query orchestration, recipes, prompt planning, memory/cache policy, CE-to-MCP selection and execution flow | UI state, business authorization, MCP runtime internals, provider clients |
| MCP Server | Executable tool contracts, catalog metadata, retrieval enforcement, template/native execution, provider adapters | CE orchestration, Business Service session state, broad fallback from explicit scoped-empty inputs |
| File Processing | Upload processing, parsing, chunking, embedding/index publication, processing status truth | Ask AI orchestration, legal matter state, UI presentation truth |
| Shared Layer | Stable domain-neutral primitives reused by multiple services | Product-specific policy, vertical business rules, one-off request shapes |
| OmInsights Docs | Durable mental models, QA lessons, operations gates, historical context | Runtime proof by itself, binding implementation law unless promoted to playbooks |

## Verify Mode Matrix

Run the smallest command set that proves the changed boundary, then add the repo
gate when the risk is broad. Prefer commands that fail for different reasons so
one green suite does not hide another class of drift.

| Repo | Minimum release evidence for touched code |
|---|---|
| `om-insights-ui` | `npm run test:unit` or targeted unit specs when present, `npm run validate:ui-boundaries`, `npm run typecheck`, `npm run build -- --configuration=production`, `git diff --check`, cleanup greps for `.only`, `.skip`, tracked reports, and retired Ask AI payload fields |
| `om-insights-business-service` | focused unit tests, `make test-unit`, `make verify`, `.venv/bin/python -m ruff check .`, `.venv/bin/python -m py_compile app.py`, `git diff --check`, cleanup greps for skipped tests, dead placeholders, and forbidden cross-service imports |
| `om-insights-context-engine` | focused unit tests, `make test-unit`, `make verify`, `uv run ruff check .`, `uv run python -m py_compile context_engine/app.py`, `git diff --check`, cleanup greps for stale recipes, skipped tests, live network usage in unit tests, and CE/MCP import bleed |
| `om-insights-mcp-servers` | focused tool/catalog/retrieval tests, `make test-unit`, explicit tool-contract tests when schema or seed data changed, `make verify`, `ruff check .` with the repo's available runner, `python -m py_compile mcp_server/app.py`, `git diff --check`, cleanup greps for skipped tests, stale test folders, and real provider/network usage |
| `file-processing-service` | focused parser/chunker/provider tests, service verify command, app/load or compile check, idempotency and sink-write proof for async processing, `git diff --check`, cleanup greps for local/prod path drift |
| `ominsights-docs` | link/path sanity by reading touched indexes, `git diff --check`, no stale current-truth claims, no service-root architecture docs when ownership belongs in docs |

The unspoken truth from the MCP unit-test pass: a repo can have all unit tests
passing while lint still exposes stale imports and drift in the test framework.
That is why `ruff`, compile/app-load checks, cleanup greps, and diff hygiene are
not optional decoration.

## Cleanup Grep Checklist

These checks are intentionally blunt. They catch the embarrassing failures
before a reviewer or production user does.

```bash
git diff --check
find tests/unit -type d -empty -print
rg -n "\.only\(|describe\.only|it\.only|test\.only|\.skip\(|describe\.skip|it\.skip|test\.skip|pytest\.mark\.skip" tests src app mcp_server context_engine services api || true
rg -n "TODO-only|placeholder|compatibility shell|legacy fallback" tests src app mcp_server context_engine services api || true
```

Interpretation matters. A hit inside a test that intentionally proves
placeholder rejection is not stale code. A hit in a runtime fallback that revives
deleted state, broadens scoped-empty search, or hides backend drift is a release
risk.

## Document The Learning

Document only lessons that will prevent repeated confusion, not every small
bug. Pick the smallest durable home:

| Learning | Put It Here |
|---|---|
| Local package ownership is easy to misunderstand | short package `__init__.py` docstring |
| Cross-service source-of-truth model or release gate | `ominsights-docs/architecture/` or `ominsights-docs/operations/` |
| CE/MCP tool, retrieval, cache, or provider lesson | `ominsights-docs/ce-mcp/` |
| File processing current runtime truth | `ominsights-docs/document-processing/` |
| QA lessons and integration-test design inputs | `ominsights-docs/qa/` |
| Binding implementation law | `.ai-playbooks/`, only after explicit approval |

Good breadcrumbs say what the package owns, what it must not import, and where
the adjacent concern lives. They should not execute code, import runtime
dependencies, or become mini architecture novels.

## Risk And Future Corpus Learning

When a verification pass finds a real defect or near miss, capture four facts:

1. Trigger: what made the issue visible.
2. Boundary: which service should have owned the truth.
3. Fix or deferral: what changed now, or the exact condition for fixing later.
4. Proof: the command, test, or smoke path that would catch it next time.

Examples worth recording:

| Trigger | Learning |
|---|---|
| Unit tests pass but `ruff check .` fails | Hygiene gates protect the test framework itself, not only runtime code |
| UI revives a backend-missing Ask AI session | Browser cache is convenience only; Business Service session truth wins |
| Explicit empty document scope falls back to workspace search | Scoped-empty means no results, not broad fallback |
| Provider data lacks dates or hearing fields | Legal UI must show unknown/unavailable states, not infer legal truth |
| Async route returns success without sink verification | Success means the intended sink was written, not only that work was attempted |

## Monthly Review Loop

Once a month, review the last production bugs, failed verification commands,
stale docs, low-coverage critical branches, and repeated agent confusion.

Promote repeated patterns into the right source of truth:

1. Fix local package breadcrumbs if ownership was unclear.
2. Update an operations or architecture doc if the lesson is durable context.
3. Add a playbook rule only when the lesson is repeated enough to become
   implementation law.
4. Archive or delete stale docs that still look current.
5. Keep one current source of truth instead of preserving contradictory history.

The goal is not ceremony. The goal is compounding clarity: each hard bug should
make the next bug easier to prevent, diagnose, or safely defer.
