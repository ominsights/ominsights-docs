# QA Work 26: CE/MCP CP5 Pre-CP6 Hardening

Status: CP5 setup gate hardened and passed on live local services.
Run ID: `qa-cp5-20260520e`.
Report: `om-insights-context-engine/tests/integration/reports/qa-cp5-20260520e/CP5_LIVE_SETUP_GATE.md`.

## What Changed

| Area | Hardening Added | Why It Matters |
|---|---|---|
| FP corpus | Expanded from 12 to 16 PDFs | Adds same-tenant duplicate filename, numbered clause addendum, short multi-deadline eviction order, and tenant-B board-resolution contamination trap. |
| Fixture generation | Generated path now includes `business_id/document_id/filename` | Prevents silent overwrite when two documents in the same business share the same original filename. |
| Document readiness | Checks every chunk, not just one sample | Catches mismatched `chunks_count`, missing content, missing embeddings, non-uniform dimensions, missing provider/model metadata, and unsearchable published chunks. |
| Tenant integrity | Added QA-scope chunk integrity probe | Catches orphan QA chunks and wrong-tenant chunk/document mappings before CP6 blames answer quality. |
| Retrieval probes | Expanded vector probes from 3 to 7 | Covers new edge docs and tenant B retrieval, with expected top-document and score checks. |
| CE/MCP smoke | Expanded forced `document_search` smokes from 3 to 6 | Proves CE request contract, MCP execution, `tools_used`, source attribution, and latency for core and edge docs without running CP6. |
| Log scanner | Hardened false-positive parsing | Avoids treating INFO fields such as `llm_timeout_seconds`, `post_turn_hooks_failed: 0`, and `degraded_mode: false` as failures. |

## Live Result

| Gate | Result |
|---|---:|
| Validation | Pass |
| FP ingestion | 16/16 completed |
| Document readiness | 16/16 passed |
| Known phrase probes | 16/16 passed |
| Tenant chunk integrity | Pass |
| Vector index | Pass, `vector_index` READY/queryable, 1536 dimensions |
| Vector probes | 7/7 passed |
| CE→MCP smoke probes | 6/6 passed |
| Log issues | None in scanned window |

## Remaining CP6 Watch Items

| Observation | Risk | CP6 Handling |
|---|---|---|
| Known-phrase matched chunks still have `page_number: null` | Answers can cite documents, but page-level citation trust is weaker. | Keep citation checks document-level for now; record page attribution as FP fix-on-touch unless CP6 requires page-specific UX. |
| CE smoke responses did not expose `context_strategy.actual.evidence` | Step-level evidence-planning assertions may be harder to evaluate from the public response. | CP6 must assert the field explicitly and classify missing trace as a response-contract weakness, not an answer-quality failure. |

## CP6 Readiness Call

CP5 is no longer only a happy-path upload/index check. It now proves duplicate filename safety, stronger chunk integrity, tenant-B retrieval, vector index readiness, and real CE→MCP `document_search` execution before the 60-query quality matrix starts.
