# CE/MCP Integration QA Checkpoints 0-3 Holistic Review

Status: approved to proceed to Checkpoint 4 harness skeleton and fixture generation.

Review date: 2026-05-20

## Scope Reviewed

| Area | Review Result |
|---|---|
| Runtime baseline and startup assumptions | Acceptable for CP4. Local stack uses `/Users/yaswanthmuppala/Om_Projects/start_all.sh`, logs under `/Users/yaswanthmuppala/Om_Projects/logs`, direct CE `localhost:8000`, MCP `localhost:8001`, FP `localhost:8002`, and optional BS proxy `localhost:8005`. |
| Tier 2 cache branch | Acceptable as separate branch only. Main QE must bypass response cache or use unique sessions; cache semantics must run separately with explicit policy opt-in. |
| Corpus manifest | Strong. 12 realistic documents across 2 tenants, 3 projects, 3 vector probes, 1 KB fixture, and 1 cross-session checkpoint fixture. |
| Query matrix | Strong. 60 main queries, 15 known-answer queries, 8 cache branch queries, and coverage across document search, risk/readiness, cross-document comparison, general research, edge cases, negative cases, and tenant isolation. |
| Harness design | Approved after second-pass hardening. It now distinguishes harness failure from product failure, handles auth, vector readiness, seed contracts, log correlation, timing budgets, and redaction. |

## Validation Evidence

| Check | Result |
|---|---|
| `corpus_manifest.json` JSON parse | Pass |
| `query_matrix.json` JSON parse | Pass |
| CP2 and CP3 markdown ASCII check | Pass |
| Corpus count | 12 documents: 10 Business A, 2 Business B contamination traps |
| Query count | 60 main quality queries, 8 cache semantics queries |
| Known-answer subset | 15 queries: `Q001-Q015` |
| Vector probes | 3 probes: rental notice, Section 138 notice, plaintiff evidence readiness |
| Supporting context fixtures | 1 KB entry, 1 CE session checkpoint |
| Tenant-scope validation | Pass with one intentional negative exception: `Q056` scopes Business A to `B-DOC-001` to test malicious/wrong-business document scope handling |

## High-Value Decisions Preserved

| Decision | Why It Matters |
|---|---|
| Direct CE is the primary test endpoint | Keeps QA focused on CE/MCP runtime quality instead of BS/UI auth and UX behavior. |
| FP is used only for ingestion/chunking/embedding | Gives real searchable chunks without turning this into a BS upload E2E suite. |
| Known-answer subset is mandatory | Catches wrong-clause/wrong-document retrieval that an LLM judge can miss. |
| Business B has conflicting similar documents | Exposes tenant contamination and filename/scope bugs. |
| Vector readiness blocks full QE | Prevents false CE failures when the actual issue is missing/wrong vector index or embedding mismatch. |
| Cache branch is separate | Prevents cache hits from hiding tool selection, evidence planning, and grounding defects. |
| Harness verdict is separate from product verdict | Stops broken setup/logging/ingestion from being misclassified as CE/MCP answer quality. |
| `domain=legal`, `data_type=general` | Matches the current CE request contract; `data_type=legal` would fail validation today. |

## Fix-Later Items From Holistic Review

| Priority | Item | Why It Helps |
|---|---|---|
| P0 | Add fixture/schema validators in CP4 using the real JSON keys: `vector_index_probe_queries`, `known_answer_queries`, `assertion_profile`, `persona`, and `workflow`. | Prevents silent drift between human docs and executable fixtures. |
| P0 | Encode intentional negative exceptions such as `Q056` in validator config, not as ignored errors. | Makes malicious-scope tests explicit and prevents accidental real scope mistakes from being waived. |
| P0 | Expose or persist MCP vector search metrics beyond logs, or at least capture them in tool execution records. | Today `vector_hit_count` and `vector_top_score` are log-only; log-only QA is brittle and harder to automate. |
| P0 | In CP4, keep `request_id` under CE's 100-character model limit and put longer trace context in `metadata.integration`. | Avoids request validation failures before the actual runtime is tested. |
| P1 | Normalize CP2 wording from `context_strategy.actual.evidence` to the live fields `evidence_planning_status` and `evidence_plan`. | Reduces confusion when writing assertions against the real response envelope. |
| P1 | Add a dry-run/validate-only phase before any DB writes, FP processing, or LLM calls. | Saves time and provider cost; catches bad manifests before runtime mutation. |
| P1 | Make environment snapshots first-class: auth mode, cache mode, provider/model, embedding dimensions, vector index name, and service health. | Explains failures caused by local runtime drift instead of answer quality. |
| P1 | Add report redaction for env secrets, API keys, bearer tokens, raw chunks, and full prompt text. | Lets reports be reviewable without leaking sensitive data. |
| P1 | Add generated-artifact hygiene: raw responses and generated PDFs should be run artifacts, not accidentally committed. | Keeps the repo small and avoids leaking large legal fixtures/responses. |
| P2 | Consider whether CE should eventually accept `data_type=legal` or whether `domain=legal` is the permanent vertical signal. | The current split works, but the naming may confuse future callers and tests. |
| P2 | Consider a small direct MCP probe helper only if the streamable HTTP client path is stable; otherwise start with CE probe plus MCP log correlation. | Avoids spending too much CP4 time on MCP client plumbing before the core harness exists. |

## Product-Risk Lens

| Risk | Current Mitigation |
|---|---|
| Wrong document cited with plausible answer | Known-answer checks, required source IDs, forbidden source IDs, and contamination tenant. |
| General legal research silently retrieves private documents | General research profile forbids `document_search` without executable scope. |
| Required-evidence tools run without scope | Negative queries expect `scope_required` or insufficient evidence instead of guessing. |
| Cross-session memory leaks across users or sessions | Checkpoint fixture uses same business/user and different session; CP4 must assert user/business scope. |
| Cache reuses scoped answer across scope/session/business | Separate cache branch tests exact/semantic cache with scope and tenant changes. |
| Retrieval setup failure looks like weak LLM answer | Vector readiness and harness/product verdict separation. |
| Logs hide silent failures behind HTTP 200 | Log analysis starts from run cursor offsets and maps findings by request/time window. |

## CP4 Entry Criteria

Checkpoint 4 can start now with these constraints:

1. Implement skeleton and fixture generation first; do not run the 60-query matrix yet.
2. Add validators before ingestion code.
3. Add dry-run and validate-only CLI paths before any mutating phase.
4. Generate deterministic PDFs or clearly block/fallback with a report warning if PDF generation is unavailable.
5. Stop before full QE until preflight, seed validation, FP ingestion, and retrieval/vector probes pass.

## Signoff

Checkpoints 0-3 are good enough to proceed. The highest-value CP4 implementation path is: typed fixture models, validators, dry-run, deterministic fixture generation, scoped cleanup plan, and only then ingestion/probe code.
