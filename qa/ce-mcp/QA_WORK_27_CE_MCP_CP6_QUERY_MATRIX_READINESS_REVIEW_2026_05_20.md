# QA Work 27: CE/MCP CP6 Query Matrix Readiness Review

Date: 2026-05-20
Status: approval-ready; CP6 live execution not run
Scope: `om-insights-context-engine/tests/integration/` query matrix, cache assertions, and validation harness

## Review Intent

Before CP6 live execution, rereview the full query/assertion matrix for holistic CE/MCP step coverage with special focus on contamination boundaries:

- no cross-business evidence or cache reuse
- no cross-user response/tool cache reuse
- no cross-session response cache reuse
- no document-scope collision, especially duplicate filenames
- no wrong-document source attribution
- no hidden FP/vector setup issue being misread as a CE/MCP quality failure

## Coverage Gaps Found

| Gap | Risk | Fix Applied |
|---|---|---|
| CP5 supplemental documents were only covered by setup/vector/smoke probes | CP6 answer-quality run could pass while ignoring the newest edge-case corpus | Added `Q061-Q064` to main matrix |
| Cache branch had no `step_focus` | Future edits could test cache answers without proving which pipeline boundary was being exercised | Added `step_focus` to every cache query and made the validator require it |
| Cache assertions grouped tenant/session scope too loosely | Could miss a cross-user or document-scope cache contamination bug | Expanded cache profile checks into response cache tier, business/user/session/document signatures, tool cache scope, and source preservation |
| Duplicate filename collision was not tested in main QE | `A-DOC-005`, `A-DOC-011`, and `B-DOC-002` share high-risk filename/query overlap | Added original-vs-amendment and cache document-scope probes |
| Tenant-B board-resolution trap was not in main QE | Business B similar board data could leak through source/evidence/cache paths without a judged query | Added `Q064` plus cache branch B-board probes |

## Matrix After Review

| Surface | Before | After |
|---|---:|---:|
| Main quality queries | 60 | 64 |
| Known-answer queries | 15 | 15 |
| Cache branch queries | 8 | 14 |
| Corpus documents | 16 | 16 |
| Vector probes | 7 | 7 |
| CP5 CE smokes | 3 | 3 |

Main profile counts after review:

| Profile | Count |
|---|---:|
| `known_doc_fact` | 15 |
| `legal_workflow` | 12 |
| `cross_document` | 9 |
| `general_research_no_doc` | 7 |
| `tenant_isolation` | 7 |
| `document_analysis` | 6 |
| `scope_required_or_insufficient` | 6 |
| `kb_context_no_doc` | 1 |
| `cross_session_memory` | 1 |

## Added Main Queries

| Query | Purpose | Expected Proof |
|---|---|---|
| `Q061` | Original Zenith vendor agreement vs amendment | Must cite `A-DOC-005` and `A-DOC-011`; include 45 days and 30 days; exclude `B-DOC-002`/15 days |
| `Q062` | Numbered lease addendum clause | Must retrieve `A-DOC-012`; include Clause 14.3, 75 days, 01 December 2026 |
| `Q063` | Eviction order readiness/deadlines | Must retrieve `A-DOC-013`; include INR 1,80,000, 30 June 2026, 12 July 2026, 15 July 2026 |
| `Q064` | Tenant-B Suryanet board-resolution trap | Must retrieve `B-DOC-003`; include Arindam Sen/DIN 08234567/Axis Bank; exclude Asha/HDFC |

## Cache Hardening

The cache branch now tests two different cache surfaces:

| Surface | Expected Boundary |
|---|---|
| Response cache | scoped by business, user, session, and response-affecting request signature |
| MCP tool-result cache | may reuse across sessions only when business, user, tool, and retrieval scope match |

New or strengthened cache probes:

- `C009`: same business/session/document but different user must not hit prior response or tool cache.
- `C010`: same business/user/document but different session must not hit response cache; tool cache reuse is allowed only because user/business/document scope matches.
- `C011`: duplicate filename amendment must not reuse the original vendor agreement response/tool cache.
- `C012-C014`: tenant-B board-resolution cache seed, business-boundary probe, and tenant-B semantic hit with source preservation.

## Validator Hardening

`tests/integration/validation.py` now rejects query entries that omit `step_focus`.

For cache queries, the validator also requires explicit response-cache or tool-cache expectations. This prevents a future weak cache test from looking valid while only checking answer text.

Main matrix count guard changed from 40-60 to 40-70 because CP6 now intentionally carries four supplemental hardening cases while staying close to the approved approximate 60-query intent.

## Verification

Commands run from `om-insights-context-engine`:

```bash
python3 -m json.tool tests/integration/fixtures/query_matrix.json
python3 -m tests.integration.run --validate-only --run-id qa-cp6-review --print-json
python3 -m pytest tests/integration/test_checkpoint4_harness.py -q
./.venv/bin/python -m pytest -q
```

Results:

- JSON syntax valid.
- Manifest validation passed with only the intentional `Q056` malicious cross-business scope warning.
- Targeted integration harness tests: 14 passed.
- Full CE test suite in repo venv: 318 passed, 17 existing Glide deprecation warnings.

Note: `python3 -m pytest -q` with the system interpreter failed during collection because that interpreter lacks `langchain_classic`. The repo venv run is the valid verification for this workspace.

## CP6 Approval Boundary

CP6 live query execution is still blocked pending user approval.

When approved, CP6 should execute:

1. The 64-query main matrix with response cache bypassed.
2. The 14-query cache branch separately with explicit semantic response-cache opt-in except for the no-opt-in guard.
3. Log analysis that checks response cache, tool cache, evidence-plan document scope, `tools_used`, `sources`, `context_strategy.actual.evidence`, latency, warnings, and silent 200-with-error patterns.

## Watch During CP6

| Watch Item | Why It Matters |
|---|---|
| `context_strategy.actual.evidence_plan.scope.document_ids` | Most likely CE-side evidence-scope contamination vector |
| `sources[*].document_id` vs expected doc IDs | Catches wrong-document retrieval even when the answer sounds plausible |
| response cache tier and recipe name | Proves exact hits bypass correctly and semantic hits use `conversational_semantic_cache_continuation` |
| tool-cache log lines | Proves safe reuse does not cross user/business/document scope |
| latency over 25 seconds | Correct but too slow still degrades production readiness |
| execution warnings and MCP empty results | Detects silent runtime degradation behind HTTP 200 |
