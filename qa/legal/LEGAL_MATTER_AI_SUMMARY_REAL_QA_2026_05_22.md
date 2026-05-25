# Legal Matter AI Summary Real QA

Date: 2026-05-22
Owner: Codex QA run
Scope: Business Service, Context Engine, MCP Server, File Processing, OmInsights UI local runtime

## Purpose

Validate the provider-backed Legal matter AI summary and summary enrichment flow against real local services, real MongoDB, real CE/MCP execution, real LLM calls, and the configured Indian Kanoon provider token. This report tracks checkpoint evidence and fixes found during the run.

## Test Data

Requested CNR candidates:

| CNR |
|---|
| APGU1E0006582015 |
| APGU1E0008652025 |
| APGU230001392018 |
| APGU170003912025 |
| APGU170000142019 |

Existing local document corpus at CP0:

| Collection | Evidence |
|---|---|
| `business-service.documents` | 16 completed QA documents observed |
| `business-service.document_chunks` | 97 chunks observed |
| `business-service.document_chunks.embedding` | 97 embedded chunks observed |

## Checkpoint Status

| Checkpoint | Status | Notes |
|---|---|---|
| CP0 Environment and source-control gate | Passed | Repos clean, services healthy, live MCP catalog gap identified for CP1 |
| CP1 MCP seed and tool catalog gate | Passed | Seeded target `mcp-server.tools`, invalidated live MCP catalog cache, verified MCP Streamable HTTP discovery sees enrichment tool |
| CP2 Provider and CE smoke gate | Passed | Real Indian Kanoon, real LLM, real CE artifact chain, and enrichment patch smoke passed after generic schema and normalization hardening |
| CP3 Browser CNR import gate | Passed | Real BS CNR preview/confirm path created matter, timeline, project, source ledger, and async summary worker using `APGU1E0006582015` |
| CP4 Initial AI summary gate | Passed | Full real CE/MCP artifact chain completed, research persisted, exact eCourts/Indian Kanoon source refs preserved, no unsourced risk flags persisted |
| CP5 No-delta, idempotency, retry gate | Passed | Fresh post-fix matter returned `no_new_sources` twice, created no enrichment rows, and did not mutate matter `updated_at` |
| CP6 Uploaded document delta enrichment gate | Passed | Real linked-document delta produced a completed enrichment summary after catalog/schema, optional-evidence, and source-ref hardening |
| CP7 Lawyer note delta enrichment gate | Passed | Note-only delta completed with no document re-delta, no document search, canonical `lawyer_note` source refs |
| CP8 Combined delta and conflict gate | Passed | Combined document+note delta completed with scoped evidence; stale-base worker message failed before CE with no MCP execution |
| CP9 Data isolation and security gate | Passed | Cross-business API access and document search stayed tenant-scoped; unresolved explicit document scopes now fail closed before retrieval |
| CP10 Soak and lawyer abuse gate | Passed | Ran unrelated-source replay, no-delta replay, multi-CNR preview, and fresh OS/CPC initial-summary run; fixed generic artifact compaction and prompt over-inference issues |
| CP11 Cleanup, fixes, and signoff | Passed with residual watch items | Targeted BS, CE, MCP suites passed; diff/secret checks clean; not a full all-repo production deploy rehearsal |

## CP0 Environment And Source-Control Gate

Runtime timestamp: `2026-05-22T21:09:17Z`

Repository status:

| Repo | Branch state |
|---|---|
| `om-insights-business-service` | `main...origin/main`, clean |
| `om-insights-context-engine` | `main...origin/main`, clean |
| `om-insights-mcp-servers` | `main...origin/main`, clean |
| `om-insights-file-processing` | `master...origin/master`, clean |
| `ominsights-docs` | `main...origin/main`, clean before this QA report |

Local service health:

| Service | URL | Status |
|---|---|---|
| Business Service | `http://localhost:8005/health` | 200 |
| Context Engine | `http://localhost:8000/health` | 200 |
| MCP Server | `http://localhost:8001/health` | 200 |
| File Processing | `http://localhost:8002/health` | 200 |
| OmInsights UI | `http://localhost:4200` | 200 |

Required local secrets/config presence from `.env.local`:

| Variable | Presence |
|---|---|
| `MONGODB_URI` | present |
| `MCP_INDIAN_KANOON_API_TOKEN` | present |
| `OPENAI_API_KEY` | present |
| `CE_API_KEY` | present |
| `JWT_SECRET` | present |
| `LLM_PROVIDER` | present |

Live Mongo baseline:

| Database.Collection | Result |
|---|---|
| `mcp-server.tools` | 5 of 6 required summary-chain slugs present |
| `business-service.vertical_legal_matter_ai_summaries` | 0 docs |
| `business-service.vertical_legal_matter_source_ledger` | 0 docs |
| `business-service.vertical_legal_matters` for requested CNRs | 0 docs |

CP0 finding:

| Severity | Finding | Decision |
|---|---|---|
| P1 setup blocker | Live `mcp-server.tools` has `document_search`, `legal_research_query_builder`, `legal_authority_search`, `precedent_research`, and `legal_case_summary_generation`, but is missing `legal_case_summary_enrichment`. | Fix in CP1 by applying MCP seed to target catalog, invalidating MCP cache, and verifying live runtime sees the tool. |
| P2 environment stability | Business Service, CE, and MCP logs show MongoDB SSL handshake timeout background errors, while health checks and direct Mongo MCP queries work. | Track during QA. If real requests fail or latency spikes, treat as runtime stability issue instead of ignoring as log noise. |

## CP1 MCP Seed And Tool Catalog Gate

Seed validation:

| Command | Result |
|---|---|
| `uv run python -m scripts.seed_tools --validate-only` | 10 seed definitions validated |

Target seed:

| Target | Result |
|---|---|
| `mcp-server.tools` | 10 tools seeded |
| `legal_case_summary_enrichment` | inserted |
| Existing system tools outside seed set | preserved |
| Tool catalog indexes | created or confirmed |

Live catalog cache:

| Action | Result |
|---|---|
| `POST /internal/cache/invalidate-tools?business_id=qa-lawfirm-a` | 200, success |

Live MCP runtime discovery:

| Check | Result |
|---|---|
| MCP meta-tools | `get_available_tools`, `execute_tool` |
| `get_available_tools(domain=legal, tier=free, business_id=qa-lawfirm-a)` | 10 tools |
| `legal_case_summary_enrichment` discovered | yes |

CP1 findings:

| Severity | Finding | Decision |
|---|---|---|
| P3 local-ops footgun | Running the seeder after plain `source ../.env.local` left values unexported and caused fallback to `mongodb://localhost:27017`. | QA used `set -a; source ../.env.local; set +a`. Keep this in mind for docs or script ergonomics if it bites again. Not a product blocker. |

## CP2 Provider And CE Smoke Gate

Runtime covered:

| Flow | Result |
|---|---|
| Direct MCP `legal_authority_search` against Indian Kanoon | Passed with hydrated `document_excerpt`, citation metrics, public Indian Kanoon URLs, and provider metadata |
| Direct MCP `legal_research_query_builder -> legal_authority_search -> precedent_research` | Passed with 4 key precedents and `source_quality_summary` |
| CE `/v1/context-engine/extract` with `active_tools=["legal_case_summary_generation"]` | Passed, completed with `degradation_level=none` |
| CE `/v1/context-engine/extract` with `active_tools=["legal_case_summary_enrichment"]` | Passed, completed with source-backed live-state patch operations |

Important evidence:

| Check | Evidence |
|---|---|
| Initial summary chain latency | Last clean run: about 38s |
| Initial summary sections | `case_overview`, `current_status`, `key_issues`, `precedent_summary`, `risk_flags`, `lawyer_attention_points`, `source_refs` |
| Initial summary quality | Separate key issues, 2-3 sourced risk flags, 5 lawyer attention points, Indian Kanoon source refs |
| Enrichment smoke latency | Last clean run: about 9s |
| Enrichment patch output | 3 append operations against `key_issues`, `lawyer_attention_points`, and `source_refs` using `lawyer_note:note_1:body` |
| Enrichment invariant | Existing summary was not regenerated and no authority search was run |

Fixes applied during CP2:

| Severity | Finding | Fix |
|---|---|---|
| P1 chain blocker | `precedent_research` LLM returned flat `source_quality_summary` sibling fields, causing schema validation failure and blocking `legal_case_summary_generation`. | Added generic `object_from_sibling_fields` output normalization and wired it for `precedent_research`. |
| P1 chain blocker | Hydrated precedent research sometimes exceeded the original output budget and produced invalid JSON. | Raised `precedent_research` output budget to 3600 tokens, reduced temperature to 0.1, and constrained output to top 4 usable authorities. |
| P1 correctness blocker | Indian Kanoon results do not always include citations, but `precedent_research.key_precedents[].citation` required a string. | Allowed `citation` to be `string | null` while keeping `document_id` and URL required for verification. |
| P1 chain blocker | `legal_case_summary_generation` risk flags sometimes included synonym or helper fields such as `risk`, failing strict `additionalProperties=false`. | Added generic object-array alias/default/drop normalization and wired it for `risk_flags`. |
| P1 chain blocker | `legal_case_summary_generation` sometimes omitted `model_metadata`, despite it being telemetry rather than lawyer content. | Added explicit path defaults for `matter_ai_summary.warnings` and `matter_ai_summary.model_metadata`. |
| P2 product-quality issue | `key_issues` sometimes returned as one numbered paragraph or as numbered list strings. | Added generic numbered-list splitting and prefix stripping for string-list field coercions, wired to initial summary `key_issues`. |
| P1 enrichment blocker | `legal_case_summary_enrichment` sometimes added root helper fields such as `completed`. | Added root-level drop normalization for known non-contract helper fields. |
| P1 enrichment blocker | `legal_case_summary_enrichment` sometimes flattened `readiness_flags` and `new_issue_candidates` beside `source_signal_hints`. | Reused generic `object_from_sibling_fields` to re-nest source signal hints. |

CP2 operational findings:

| Severity | Finding | Decision |
|---|---|---|
| P2 runtime footgun | MCP does not run with reload locally. Code changes and some seed changes require MCP restart plus CE reconnect. | During QA, restart MCP and then CE after MCP runtime code changes. This should be documented in local QA runbooks. |
| P2 latency concern | Final summary generation sometimes took about 49s for a single LLM call, even with only about 3k tokens. | Not a correctness blocker for async workflows. Keep as a soak-test watch item and revisit provider/model routing if it repeats. |
| P2 environment stability | Atlas SSL handshake timeout occurred during one seed attempt and succeeded on retry. | Continue monitoring during real CNR/browser QA. A transient should not be ignored if it repeats under the five-CNR run. |

## CP3 Browser CNR Import Gate

Runtime covered:

| Flow | Result |
|---|---|
| Public BS delete route for previous QA matter | Passed, old active CNR matter deleted before each rerun |
| Public BS CNR preview route | Passed, `APGU1E0006582015` returned `status=ready` |
| Public BS CNR confirm route | Passed, created latest matter `7db32be3-c2a0-4551-ae78-e5070ab54271` and linked project `proj_bf6259526939` |
| Local async summary worker | Passed, started from confirm flow with `action=generate_legal_matter_ai_summary` |

Persisted import evidence:

| Check | Evidence |
|---|---|
| Matter title | `State SHo Amaravathi P.S. vs Chegu Paparao` |
| Court/provider | `PRL. JUNIOR CIVIL JUDGE COURT`, `ecourts_india` |
| CNR facts | `INDIAN PENAL CODE, 1860 - 468`, next date `2026-06-05`, latest stage `STAY` |
| Timeline volume | 136 timeline events imported |
| Source ledger | 1 `court_snapshot` ledger entry for snapshot `65de9750-2175-452a-a0f8-0567d546a891` |

CP3 findings:

| Severity | Finding | Fix or decision |
|---|---|---|
| P2 QA correctness | A previous run could complete before FastAPI reload picked up changed BS code. | Reran after reload and MCP cache invalidation; CP3 evidence uses the post-reload matter. |

## CP4 Initial AI Summary Gate

Runtime covered:

| Flow | Result |
|---|---|
| CE `/v1/context-engine/extract` from BS worker | Passed with real LLM and MCP tools |
| CE artifact auto-materialization | Passed, 4 tools executed in order |
| MCP `legal_authority_search` | Passed, Indian Kanoon search plus document fragment/full-doc hydration |
| BS summary persistence | Passed, completed summary stored in `vertical_legal_matter_ai_summaries` |
| MCP execution sink | Passed, 4 `mcp-server.tool_executions` records for request `legal-matter-summary-qa-lawfirm-a-874d84ba-3a2f-40fc-bbc3-48e3525f2a44` |

Latest clean summary evidence:

| Check | Evidence |
|---|---|
| Summary id | `ea3c7e67-ac9e-45be-8e62-95ec217084cb` |
| Status/mode | `completed`, `generation_mode=initial` |
| Tool executions | `legal_research_query_builder`, `legal_authority_search`, `precedent_research`, `legal_case_summary_generation` all succeeded |
| Tool latency | Approx `2.0s`, `7.5s`, `20.5s`, `13.2s` respectively |
| Persisted research | 2 key precedents with `document_excerpt` quality |
| Risk flags | 2 persisted risk flags, both with exact source refs such as `business_on_date:2026-05-14:fe9e9e4d5cdb:135`, `matter:stage`, and `matter:last_business_text` |
| Source refs | Exact eCourts refs plus Indian Kanoon URLs for `51186225` and `161504345` |
| Warnings | None on latest clean run |

Fixes applied during CP4:

| Severity | Finding | Fix |
|---|---|---|
| P1 product-trust issue | CE could return `matter_ai_summary` successfully while BS persisted `{}` for `research_results`, losing precedent provenance needed for enrichment and future refresh stability. | Added generic CE structured response support for requested intermediate artifacts through `metadata.execution_policy.return_artifacts`; BS now requests and persists `research_results` from `artifact_outputs`. |
| P1 schema drift | `legal_case_summary_generation` returned a risk flag missing required `label`, failing strict schema validation. | Added generic default fields for risk-flag object-array normalization and tested the contract. |
| P1 citation quality | Source refs were sometimes persisted as Python-like dict strings, e.g. `{'title': ...}`. | Added generic `source_ref` object formatting in MCP template normalization and wired it to summary source refs and nested risk flag source refs. |
| P2 summary quality | `key_issues` could collapse into one long truncated paragraph. | Raised per-item length, tightened prompt to require 3 to 5 separate concise issues, and kept numbered-list splitting normalization. |
| P2 legal search quality | Query builder over-weighted routine hearing/status text such as stay extension and accused absence instead of the substantive IPC 468 issue. | Added Indian Kanoon-oriented query guidance and few-shot examples, including IPC 468 extraction from `case_type_full`. |
| P1 trust issue | The LLM created risk flags with fuzzy prose sources like “source: matter brief” but no exact `source_refs`. | Added `matter_brief.source_ref_guide`, hardened the prompt to require exact refs, and added BS persistence enforcement that moves any remaining unsourced risk flags into warnings/attention points instead of persisting them as source-backed risks. |

CP4 residual watch items:

| Severity | Finding | Decision |
|---|---|---|
| P3 legal nuance | Indian Kanoon precedential weight is still model-assigned and jurisdiction-aware only to a basic level. | Accept for v1 with source refs and verification notes. Future legal research refresh can add stronger court-hierarchy scoring. |
| P3 UX nuance | A risk flag with `severity=cannot_determine` may still be valuable if it is source-backed, but the UI should not present it like a proven high-risk finding. | Keep as product/UI copy consideration for later. Backend now preserves source refs so UI has enough context. |

## CP5 No-Delta, Idempotency, And Retry Gate

Runtime covered:

| Flow | Result |
|---|---|
| Fresh real CNR re-import after CP5 fix | Passed, matter `fda4aaa5-a95f-4475-ac7d-715701160550` created from `APGU1E0006582015` |
| Initial source manifest baseline | Passed, `source_manifest.notes` includes `matter:fda4aaa5-a95f-4475-ac7d-715701160550:notes` |
| Summary status before any new source | Passed, `new_source_count=0`, `can_refresh=false` |
| Refresh with no new source | Passed twice, returned `refresh_status=no_new_sources` and `summary_id=null` |
| Hidden enrichment row check | Passed, summary count stayed at 1 |
| Timestamp coupling check | Passed, matter `updated_at` stayed `2026-05-22 23:05:16.497000`; only `summary_delta_checked_at` advanced |

Fixes applied during CP5:

| Severity | Finding | Fix |
|---|---|---|
| P1 cost/trust issue | A fresh matter with only the imported default note was reported as having a new `lawyer_note` delta after the initial summary. | Initial summary `source_manifest` now baselines existing matter notes using a stable note hash and created-time baseline. |
| P1 idempotency issue | Repeated refresh attempts could create duplicate enrichment rows because the same note delta appeared different after matter summary-delta bookkeeping touched the matter timestamp. | Summary delta bookkeeping no longer mutates matter `updated_at`; it uses `summary_delta_checked_at` and summary-specific fields instead. |
| P1 source-ledger correctness | `MatterSourcePacketBuilder` ignored `lawyer_note` ledger entries and synthesized notes from the matter record, which made stable ledger timestamps ineffective. | `lawyer_note` ledger entries now participate in current source assembly and win over the fallback matter note source. |

CP5 residual watch items:

| Severity | Finding | Decision |
|---|---|---|
| P3 data-model nuance | The imported default notes are product metadata, not lawyer-authored notes, but they are still represented as a `lawyer_note` source in v1. | Accept after baseline fix because it no longer creates false deltas. Future cleanup can split imported-note metadata from true user-authored notes if UI needs that distinction. |

## CP6 Uploaded Document Delta Enrichment Gate

Runtime covered:

| Flow | Result |
|---|---|
| Link completed uploaded document to the matter | Passed, public BS link route added `A-DOC-002` and created one `uploaded_document` source-ledger entry |
| Summary status after link | Passed, `new_source_count=1`, `new_source_types=["uploaded_document"]`, `can_refresh=true` |
| Refresh idempotency after a failed run | Passed, retry reused enrichment summary `d09f4c06-6113-4e32-b1af-b69271da9b4e` instead of creating a duplicate |
| CE optional evidence path | Passed after fix, enrichment tool received `evidence_chunks` produced by `document_search` |
| BS patch application | Passed, enrichment completed, base summary `bb116a29-fdaf-4f58-b25f-9cbecef28fe2` became `superseded`, matter delta count reset to `0` |
| Source-ref persistence | Passed after fix, accepted patch history and signal hints store canonical `uploaded_document` refs with source id, label, and URL |

Important evidence:

| Check | Evidence |
|---|---|
| Enrichment summary id | `d09f4c06-6113-4e32-b1af-b69271da9b4e` |
| CE request id | `legal-matter-summary-enrichment-qa-lawfirm-a-487512ce-6ed0-4f05-b5b6-cea478e0a1e0` |
| MCP enrichment execution | `legal_case_summary_enrichment`, success `true`, model `gpt-4.1-mini`, latency about `7.5s` |
| MCP accepted context | `matter_source_packet` from `request_metadata`, `evidence_chunks` from `document_search`, item count `5` |
| Patch result | 3 accepted append operations: `risk_flags`, `lawyer_attention_points`, `source_refs` |
| Signal hints | Candidate obligations and readiness flags stored only as hints, not promoted to obligations |

Fixes applied during CP6:

| Severity | Finding | Fix |
|---|---|---|
| P1 optional-evidence blocker | `allowed_tools=["legal_case_summary_enrichment"]` filtered out safe optional provider `document_search`, so enrichment could run without document evidence. | CE allowed-tool expansion now keeps read-only optional context providers declared by `accepted_context` while still letting evidence planning decide execution. |
| P1 schema blocker | Enrichment seed declared `evidence_chunks` as an object, but CE injects an array of chunk objects. | Updated `legal_case_summary_enrichment.input_schema.evidence_chunks` to array-of-object and added seed-contract coverage. |
| P1 schema drift | The model emitted string source refs in `patch_operations` and `change_log`, failing strict object-only source-ref schema. | MCP template normalization now converts string refs into structured source-ref objects for both patch operations and change log entries. |
| P1 persistence trust issue | Bare or `unknown` source refs such as `A-DOC-002` could be rejected or, worse, stored ambiguously. | BS `MatterSourceRefResolver` now maps a bare source id to a unique allowed source from the packet, and `LegalMatterSummaryPatchApplier` canonicalizes nested refs before persisting accepted patches and hints. |
| P1 lawyer-trust issue | A linked QA document from a different matter still produced a soft generalized risk. Schema-valid output can still be product-wrong. | Hardened the enrichment prompt to verify source relevance against core facts, parties, court, case number, source role, and trust state. Unrelated or illustrative sources should produce warnings, not risk or issue patches. |

CP6 residual watch items:

| Severity | Finding | Decision |
|---|---|---|
| P2 source relevance | The first live document used for CP6 was a deterministic QA fixture from another criminal matter. The prompt is now stricter, but this needs more abuse testing with deliberately unrelated documents. | Carry to CP10 lawyer-abuse tests. The code path is production-safe, but answer-quality gating needs broader real-source validation. |

## CP7 Lawyer Note Delta Enrichment Gate

Runtime covered:

| Flow | Result |
|---|---|
| Update matter notes after completed summary | Passed after fixes, public PATCH route returned 200 |
| Delta status after note edit | Passed, `new_source_count=1`, `new_source_types=["lawyer_note"]` |
| Refresh worker | Passed, summary `ed948a5f-7c3e-49dc-ac8d-cf5eac9f5386` completed |
| Evidence behavior | Passed, no `document_ids`, no `document_search`; enrichment used request metadata packet only |
| Patch application | Passed, accepted append operations for `risk_flags`, `lawyer_attention_points`, and `source_refs` |
| Source refs | Passed, all accepted note refs canonicalized to `lawyer_note` with URL `/matters/{matter_id}#notes` |

Important evidence:

| Check | Evidence |
|---|---|
| Latest CP7 summary id | `ed948a5f-7c3e-49dc-ac8d-cf5eac9f5386` |
| CE request id | `legal-matter-summary-enrichment-qa-lawfirm-a-9d63ce00-4ed5-4513-b4a1-fea7580ddada` |
| MCP tools for final CP7 run | Only `legal_case_summary_enrichment` |
| MCP accepted context | `matter_source_packet` from `request_metadata`; no `evidence_chunks` |
| Lawyer note patch | Added hearing-prep risk and attention point for absence chronology, proof of service, and stay-extension compliance submission |

Fixes applied during CP7:

| Severity | Finding | Fix |
|---|---|---|
| P1 delta correctness | Updating matter notes caused already-covered uploaded documents to appear as new deltas because packet building ignored uploaded-document ledger timestamps and fell back to matter `updated_at`. | `MatterSourcePacketBuilder` now preserves uploaded-document ledger timestamps while merging fresh document metadata, so note edits produce note-only deltas. |
| P1 route crash | Public status and refresh routes crashed with `can't compare offset-naive and offset-aware datetimes` when Mongo returned naive datetimes beside app-aware timestamps. | Packet datetime parsing now normalizes all comparisons to UTC. |
| P1 source-ref strictness | The model used `matter:{matter_id}:notes` / `{type: matter, locator: notes}` for lawyer notes, while BS required canonical `lawyer_note` refs. | `MatterSourceRefResolver` maps the matter-notes alias to a packet-allowed `lawyer_note` source only when it exists. |
| P2 useful-patch loss | `source_refs` append operations could be rejected when the model put the ref in `value` and left `source_refs=[]`. | Patch application now derives canonical operation refs from `value` for `source_refs` section appends. |
| P2 LLM drift | Note-only enrichment sometimes omitted `reason` for an otherwise source-backed operation. | MCP output normalization now adds a clear default audit reason while BS still requires resolvable source refs before applying. |

CP7 residual watch items:

| Severity | Finding | Decision |
|---|---|---|
| P3 repeated-note churn | Repeated note edits create new summary versions each time, as designed. The UX should make this explicit so lawyers understand that refresh is user-triggered versioning, not silent mutation. | Carry to UI/status design later. Backend state machine is working. |

## CP8 Combined Delta And Conflict Gate

Runtime covered:

| Flow | Result |
|---|---|
| Combined document plus note delta | Passed, linked `A-DOC-010` while preserving `A-DOC-002`, then updated lawyer notes |
| Delta status before refresh | Passed, `new_source_count=2`, `new_source_types=["uploaded_document", "lawyer_note"]`, `can_refresh=true` |
| Refresh worker | Passed, summary `ea0679f6-cf55-4972-be7a-18cf10f75396` completed |
| CE optional evidence path | Passed, MCP executed `document_search` followed by `legal_case_summary_enrichment` |
| Artifact context | Passed, enrichment received `matter_source_packet` from request metadata and `evidence_chunks` from `document_search` |
| Summary state machine | Passed, base summary `ed948a5f-7c3e-49dc-ac8d-cf5eac9f5386` became `superseded` only after the new summary completed |
| Final delta status | Passed, status returned `new_source_count=0`, `can_refresh=false` |
| Stale-base conflict | Passed, a QA-only stale enrichment message failed before `started_at` and before CE/MCP with `failure_reason="Base summary is no longer available for enrichment"` |

Important evidence:

| Check | Evidence |
|---|---|
| Combined enrichment summary id | `ea0679f6-cf55-4972-be7a-18cf10f75396` |
| CE request id | `legal-matter-summary-enrichment-qa-lawfirm-a-1289224a-4595-4a45-95bb-c8f38fbccfbb` |
| MCP tools | `document_search` success, then `legal_case_summary_enrichment` success |
| MCP accepted context | `matter_source_packet` token estimate `3601`; `evidence_chunks` item count `7`, token estimate `1244`, truncated `true` |
| Completed manifest | Documents now include `A-DOC-010` and `A-DOC-002`; notes hash updated to the CP8 lawyer note |
| Accepted patches | 2 append operations: `lawyer_attention_points` and `source_refs` |
| Source refs | Accepted patches used canonical `lawyer_note` and `uploaded_document` refs with URLs |
| Stale-base QA summary id | `c39d3fc2-6c93-4bca-8eba-222f9b34733c` |
| Stale-base MCP execution delta | `0` |

Fixes applied during CP8:

| Severity | Finding | Fix |
|---|---|---|
| P2 defensive-branch coverage | The worker had the right defensive branch for "base summary is completed but no longer latest completed", but that concurrency branch was not covered by tests. | Added `test_enrichment_worker_fails_when_base_summary_is_not_latest_completed`; it verifies failure before CE and keeps the newer completed summary intact. |

CP8 residual watch items:

| Severity | Finding | Decision |
|---|---|---|
| P2 evidence auditability | MCP execution analytics redact full `document_search` inputs, so QA can prove evidence was produced but not inspect exact `document_ids` from the execution record alone. | Accept for security, but CP9 should verify tenant and document isolation through source manifests, source refs, and direct document search behavior. |
| P3 prompt nuance | The combined run used `A-DOC-010` as a preparation analogue, not same-matter evidence. The model correctly framed it as preparation support instead of changing core facts or precedent research. | Carry broader unrelated-document abuse testing to CP10. |

## CP9 Data Isolation And Security Gate

Runtime covered:

| Flow | Result |
|---|---|
| Cross-business Legal summary status | Passed, `qa-lawfirm-b` user requesting `qa-lawfirm-a` matter returned `404 LEGAL_MATTER_NOT_FOUND` |
| Cross-business document link | Passed, `qa-lawfirm-a` attempting to link `B-DOC-001` returned `404 LEGAL_LINKED_DOCUMENT_NOT_FOUND` |
| Direct MCP cross-business document search | Passed after fix, `qa-lawfirm-a` searching explicit `B-DOC-001` returned zero results with `document_count=0` |
| Direct MCP same-business control | Passed, `qa-lawfirm-b` searching `B-DOC-001` returned 5 vector results |
| Persisted summary leak check | Passed, latest `qa-lawfirm-a` summary manifest and source refs contain no `B-DOC-*` source ids |
| Indian Kanoon secret hygiene | Passed, tracked repo scan found no committed Indian Kanoon token/password; MCP execution logs did not contain the real token or Authorization header |

Important evidence:

| Check | Evidence |
|---|---|
| B-user setup | Created local QA owner `qa_legal_owner_b` for existing `qa-lawfirm-b` fixture business |
| B on A matter | `404`, no matter data returned |
| A linking B document | `404`, message `Linked document was not found for this business` |
| MCP A search B doc after fix | `success=true`, `total=0`, `search_strategy=none`, `document_list_scoped=true`, `document_count=0`, latency about `1.5s` |
| MCP B control search | `success=true`, `total=5`, `search_strategy=vector`, `document_ids=["B-DOC-001"]` |
| Latest A summary | `contains_B_DOC=false`; manifest documents `A-DOC-010`, `A-DOC-002` only |
| Legal authority execution logs | Last 5 `legal_authority_search` records contain no real token and no `Authorization` header |

Fixes applied during CP9:

| Severity | Finding | Fix |
|---|---|---|
| P1 fail-closed performance/security hardening | MCP `document_search` returned no cross-tenant data, but unresolved explicit `document_ids` were echoed as scoped IDs and retrieval still ran, costing about `11.5s` on an impossible scope. | `BusinessServiceDocumentMetadataReader.resolve_document_id()` now returns an empty id for inaccessible documents, and `DocumentSearchHandler` exits before retrieval when explicit document scope resolves to no accessible documents. Added corpus and handler tests. |

CP9 residual watch items:

| Severity | Finding | Decision |
|---|---|---|
| P3 local QA fixture setup | The `qa-lawfirm-b` fixture had documents and a business row but no owner user, so cross-business API auth initially failed before tenant isolation could be tested. | Added local QA user directly for this run. If this corpus becomes official, seed the B owner user with the corpus instead of ad hoc setup. |
| P3 error sanitation outside happy data | A manually corrupted local user row produced a raw Pydantic validation message in a 500 response. | Not caused by product flow, but worth recording as general auth hardening debt outside this feature. |

## CP10 Soak And Lawyer Abuse Gate

Runtime covered:

| Flow | Result |
|---|---|
| Unrelated uploaded-document enrichment replay | Passed, enrichment completed as a no-op with unchanged sections and research |
| No-delta status and refresh after no-op enrichment | Passed, `new_source_count=0`, `can_refresh=false`, `refresh_status=no_new_sources` |
| Multi-CNR preview breadth | Passed for all requested CNR candidates with real provider payloads |
| Fresh CNR confirm and initial summary | Passed for `APGU170000142019` after generic CE compaction and prompt hardening |
| Live MCP seed after prompt changes | Passed, 10 tools seeded into `mcp-server.tools` and cache invalidated for `qa-lawfirm-a` |

Important evidence:

| Check | Evidence |
|---|---|
| Unrelated no-op summary id | `5360f707-3e57-40e8-a103-a2b7d1ffb46c` |
| Unrelated no-op result | `raw_response_status=no_source_backed_changes`, `change_log=[]`, sections and research byte-equal to base |
| Rejected unrelated patch reasons | `patch operation is not a direct matter source-backed change`, `source_refs patch requires a substantive accepted patch` |
| Previewed CNRs | `APGU1E0008652025`, `APGU230001392018`, `APGU170003912025`, `APGU170000142019` |
| Fresh OS/CPC matter id | `05b4bf6b-c994-4e84-9832-899f439da71b` |
| Fresh OS/CPC snapshot id | `4bff6aa6-f5b1-4193-9fac-1580f7aacb48` |
| Fresh OS/CPC summary id | `000de0dc-6813-47cb-aea2-264667c98330` |
| Fresh OS/CPC source hash | `4aeaf8db0332cdd3607f837c37823d6f5738bead79ce3458598d91110c58f929` |
| Fresh OS/CPC result after fix | `completed`, no `Order XXXIX`, no `temporary injunction`, no unsupported specific IA type |
| Conservative legal behavior | Stored summary says IA type/rule is unknown and tells the lawyer to verify IA 12/25 papers |

Fixes applied during CP10:

| Severity | Finding | Fix |
|---|---|---|
| P1 chain blocker | CE artifact token compaction converted object artifacts without `chunks/results/items` into JSON strings. `legal_research_query_builder` then received `matter_brief` as a string, violating MCP input schema and blocking the full chain. | `ToolArtifact._limit_tokens()` now preserves dict top-level type and compacts structured mappings by trimming largest nested lists/strings. Added regression coverage for object artifact type preservation. |
| P1 legal-trust issue | A fresh OS/CPC matter with generic IA pending/service text caused the chain to infer `Order XXXIX`, temporary-injunction framing, and a specific procedural rule not present in the court data. | Hardened `legal_research_query_builder` and `legal_case_summary_generation` prompts with Indian civil-procedure negative examples. The rerun now keeps IA type unknown and asks the lawyer to verify IA papers before treating a rule/relief as fact. |
| P2 prompt budget issue | `matter_brief` was capped at 2000 tokens for query building, making the chain too dependent on compressed procedural hints. | Raised `legal_research_query_builder` `matter_brief` budget to 5000 tokens so procedural context survives without overfitting one stage label. |
| P2 QA evidence trap | A direct Mongo read against an assumed normalized path showed zero timeline events even though the route/provider response had 133. | Recorded as QA discipline: trust public API/provider snapshot evidence first, then inspect persisted shape with the actual repository contract. |

CP10 residual watch items:

| Severity | Finding | Decision |
|---|---|---|
| P2 model/provenance nuance | The corrected OS/CPC summary uses Indian Kanoon cases about summons and notice service. That is reasonable background, but lawyers still need to verify IA papers before relying on the procedural posture. | Accept for v1 because the summary now states the unknown and points to verification. Future readiness should elevate "verify IA papers" as an action item. |
| P2 cost/observability | MCP model metadata reports `pass1_input=0` and `pass1_output=6305` for the final generation. This does not affect user output, but token-cost observability is not fully trustworthy. | Carry as observability debt outside the release gate unless CP11 finds regression. |
| P3 provider breadth | The CP10 fresh confirmed matter was one OS/CPC case. Other CNR previews succeeded but were not all fully imported and summarized in this run. | Accept for this gate after one full fresh import plus earlier `APGU1E0006582015` full-cycle coverage. More CNRs should be part of extended nightly QA. |

## CP11 Cleanup, Fixes, And Signoff

Regression evidence:

| Repo | Command | Result |
|---|---|---|
| Business Service | `UV_NO_SYNC=1 uv run pytest tests/verticals/legal/test_matter_ai_summary_workflow.py -q` | 35 passed |
| Business Service | `UV_NO_SYNC=1 uv run pytest tests/verticals/legal/test_import_service.py -q` | 85 passed |
| Context Engine | `UV_NO_SYNC=1 uv run pytest context_engine/tests/test_mcp_server_adapter_active_tools.py context_engine/tests/test_structured_response.py -q` | 84 passed |
| MCP Server | `UV_NO_SYNC=1 uv run pytest tests/models/test_legal_order_tool_contract.py tests/retrieval/document_search/test_document_search.py tests/retrieval/test_business_service_document_corpus.py -q` | 30 passed |
| MCP Server | `UV_NO_SYNC=1 uv run pytest tests/retrieval/document_search/test_document_search.py tests/retrieval/test_business_service_document_corpus.py -q` after formatting cleanup | 19 passed |
| MCP Server | `UV_NO_SYNC=1 uv run python -m scripts.seed_tools --validate-only` | 10 seed definitions validated |

Cleanup and review evidence:

| Check | Result |
|---|---|
| `git diff --check` for BS, CE, MCP | Passed |
| Changed-file secret/dead-name scan | Passed for Indian Kanoon token, password, email, and old `LEGAL_INDIAN_KANOON_API_TOKEN` name |
| Production-code mock language scan | Passed on changed non-test files |
| Live MCP catalog seed | Passed, 10 tools seeded into target `mcp-server.tools` |
| Live QA services | BS, CE, and MCP were exercised through real HTTP and real MongoDB during CP10 |

Fixes applied during CP11:

| Severity | Finding | Fix |
|---|---|---|
| P1 test-contract drift | The invalid-patch test expected an enrichment run with an unresolvable source ref to complete and supersede the base summary as a no-op. That would hide a bad patch and falsely mark the delta covered. | Updated the test to enforce the safer contract: failed enrichment, persisted patch history, base completed summary remains visible. |
| P1 test-contract drift | Import test expected a summary row to remain `pending` when no queue and no local worker are configured. That created invisible stuck work. | Updated the test to enforce the safer contract: `failed` with `Legal matter AI summary queue is not configured`. |
| P3 readability | New document-search fail-closed branch used cramped inline logging/return formatting. | Reformatted without changing behavior and reran MCP retrieval tests. |

Production-readiness score after CP11:

| Dimension | Score | Rationale |
|---|---:|---|
| Product correctness | 8.2/10 | Summary/enrichment now preserve sources, avoid unrelated-source mutation, fail invalid patches, and handle real CNRs. Remaining risk is legal nuance quality across broader CNR classes. |
| Scalability | 7.6/10 | Async workflow, skip-cache, provider cache, scoped evidence, and fail-closed retrieval are in place. Remaining risk is long LLM/provider latency under queue load. |
| Maintainability | 8.4/10 | Contracts are explicit, tests cover edge cases, and source refs/packets are reusable for obligations/readiness. Remaining risk is broader normalization complexity in MCP template executor. |
| AWS readiness | 7.3/10 | SQS failure visibility, env naming, and local worker gate are correct. This run did not apply a real AWS event-source mapping or run a deployed ECS/Lambda soak. |

Final release recommendation:

| Gate | Decision |
|---|---|
| Merge-readiness for code review | Yes, with the residual risks below called out in the PR |
| Production enablement | Not yet as a silent/default-on feature. Enable behind explicit Legal matter AI summary flag, queue wiring, and observability dashboard |
| Next QA | Run a longer nightly with at least 10 real CNRs across OS, NI Act, criminal, execution, and family/civil classes; verify latency, legal specificity, and source refs |

Residual risks:

| Severity | Risk | Next action |
|---|---|---|
| P1 deployment gate | Local QA used real services but not AWS SQS/event-source runtime. | Before prod, run the same worker messages through deployed SQS/Lambda or ECS worker path. |
| P2 legal quality | One OS/CPC over-inference was fixed, but Indian court-stage abbreviations are wide and messy. | Add more few-shot negatives as nightly CNR QA reveals patterns. |
| P2 observability | Token usage metadata from template tools may under-report input tokens. | Fix cost telemetry before using these numbers for billing or margin analytics. |
| P2 provider dependency | Indian Kanoon result quality varies by query and judgment hydration. | Keep source excerpts and verification warnings visible; add provider-result quality dashboard. |
