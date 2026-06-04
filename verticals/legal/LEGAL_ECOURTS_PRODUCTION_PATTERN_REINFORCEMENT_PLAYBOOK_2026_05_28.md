# Legal eCourts Production Pattern Reinforcement Playbook

Date: 2026-05-28

Status: current reference for Problems 1 through 7. This is not `.ai-playbooks` law unless promoted with explicit approval.

Audience: Legal product, Business Service engineers, UI engineers, QA, and future agents.

Primary repos:

- `om-insights-business-service`
- `om-insights-ui`
- `ominsights-docs`

## Why This Exists

Problems 1 through 7 created the first real trust spine for Legal court data, Legal matter brief sources, post-summary QA, and bounded Mongo state:

```text
Problem 1: import preview must refresh before anything can be saved.
Problem 2: UI and persisted matter fields read only lean trusted court facts.
Problem 3: refresh change detection compares canonical raw-source views, not lossy normalized matter rows.
Problem 4: intelligence brief refresh detection tracks meaningful source changes, not every hash churn.
Problem 5: AI intelligence briefs refresh only when the lawyer asks, using source deltas and curated packets.
Problem 6: Legal intelligence QA observes deterministic and LLM-judge findings without blocking lawyer access.
Problem 7: Legal Mongo state stays owned and bounded while raw provider payload corpus is preserved for future pattern learning.
```

That is solid architecture, but it is not the end of the work. The current corpus is hundreds of snapshots, not a national corpus across every Indian court, tribunal, registry practice, and provider edge case.

The unspoken truth: the system should not pretend we have solved every future court shape. We solved the failure mode. Unknown shapes now become absence, QA candidates, or raw evidence instead of confident wrong UI. This playbook explains how to turn 1,000, 10,000, and then 100,000 real imports into better rules without breaking that trust boundary.

## Provider Facts We Rechecked

Provider docs reviewed on 2026-05-28:

- Case Detail returns the full CNR-level record, including parties, advocates, judges, hearing history, orders, IAs, tagged matters, and more: <https://ecourtsindia.com/api/docs#case-detail>
- Case Refresh is async. It queues a fresh scrape and says to fetch Case Detail after the refresh window. Duplicate refresh requests inside a short window are idempotent: <https://ecourtsindia.com/api/docs#case-refresh>
- Bulk Refresh queues 2 to 50 CNRs, returns `refreshed`, `queued`, and `invalid`, and says to wait before fetching updated details: <https://ecourtsindia.com/api/docs#bulk-refresh>
- Live Enum Reference exists for case status, case type, court code, court type, and related labels: <https://ecourtsindia.com/api/docs#enum-reference>
- Cause List Search and Available Dates are separate docket/listing workflows, not Case Detail replacement: <https://ecourtsindia.com/api/docs#causelist>
- Error/rate-limit docs include 429 handling, `Retry-After` style backoff, and limits by minute/hour/day/concurrency: <https://ecourtsindia.com/api/docs#rate-limits>
- Gotchas warn about silent empty results for wrong enum codes, high court bench suffixes, NCLT trailing `0`, date formats, limited acts/sections coverage, and refresh idempotency: <https://ecourtsindia.com/api/docs#gotchas>

Product implication:

1. Search is discovery and identity help, not import truth.
2. Refresh plus Case Detail is the import/update source.
3. Enums and court structure are backend reference data candidates.
4. Cause lists are future listing evidence, not a quick patch for `next_date`.
5. Bulk refresh needs job/rate-limit orchestration after launch.

## Current Mental Model

```mermaid
flowchart TD
    A["Lawyer enters CNR"] --> B["Search candidate, display-only"]
    A --> C["POST refresh"]
    C --> D["Fetch refreshed Case Detail"]
    D --> E["Raw payload snapshot"]
    E --> F["court_record_facts, lean UI facts"]
    E --> G["canonical source view"]
    F --> H["Import preview and matter fields"]
    G --> I["Raw-vs-raw source diff on refresh"]
    I --> J["Review signals and deterministic refresh summary"]
    I --> K["QA pattern candidates for unknown shapes"]
    H --> L["Matter source ledger"]
    L --> M["Brief source fingerprints"]
    M --> N["Meaningful AI brief refresh status"]
```

The UI never calls the provider, never decides freshness, never reads raw payloads, and never infers materiality. Business Service owns the trust decisions.

## Problem 1 Review: Fresh Import

The locked invariant:

```text
No cached Case Detail can become an importable preview or matter.
```

Current shape:

- `POST /matters/import-cnr/preview` starts refresh-first import.
- Search/candidate data can render quickly while refresh runs.
- Candidate data is non-importable.
- A ready import preview is created only from refreshed Case Detail.
- Confirm rejects anything that is not a refreshed import preview snapshot.
- CNR validation is tightened at UI and BS boundaries.

Where to inspect or change:

| Concern | Code location |
| --- | --- |
| Import preview orchestration | `om-insights-business-service/services/verticals/legal/matters/court_records/import_refresh.py` |
| Confirm freshness guard | `om-insights-business-service/services/verticals/legal/matters/court_records/import_confirm.py` |
| Import response models and snapshot model | `om-insights-business-service/models/verticals/legal/imports.py` |
| Snapshot storage | `om-insights-business-service/repositories/verticals/legal/matters/court_records/court_snapshot_repository.py` |
| Angular import DTOs | `om-insights-ui/src/app/verticals/legal/models/legal-matter.model.ts` |
| Angular import UI | `om-insights-ui/src/app/verticals/legal/pages/legal-matter-list/` |

Production review loop for 1,000 imports:

| Metric | Why it matters | Action if bad |
| --- | --- | --- |
| `refreshing` to `ready` latency p50/p95 | Lawyers must not feel the system is stuck. | Tune polling window and provider timeout copy. |
| `refresh_timeout` rate by court family | High timeout means refresh path is operationally weak. | Add bulk/job status orchestration or longer async workflow. |
| `not_found_after_refresh` rate | Could be bad CNR validation, provider gaps, or user input quality. | Audit CNR patterns and provider errors before changing validation. |
| Candidate-to-ready mismatch rate | Shows how often search data was stale or incomplete. | Keep candidate neutral; consider mismatch copy if frequent. |
| Import confirm rejections | Any rejection after ready is a contract bug. | Inspect snapshot `request_kind`, `provider_transport`, and `court_record_facts`. |
| Provider 429 and credit errors | Manual import can become unreliable under launch load. | Move to rate-limit aware queueing, not UI retry loops. |

Production review loop for 10,000 imports:

- Segment by `court_code`, state, case type, status, provider error code, and refresh outcome.
- Identify courts where import is usually delayed or sparse.
- Add a tenant-safe refresh scheduler only after manual import metrics prove the need.
- Do not weaken the import invariant to reduce latency. If freshness is slow, improve orchestration, not trust policy.

What not to do:

- Do not re-add `refresh_if_missing`.
- Do not fall back to cached Case Detail after refresh fails.

## Problem 6 Review: Observe-First Intelligence QA

The locked invariant:

```text
Legal intelligence observations improve product quality, but they do not block summaries or mutate trusted facts automatically.
```

Current shape:

- Business Service runs a deterministic rule interpreter after CE returns a summary.
- Business Service repairs recoverable summary schema shape before persistence when useful matter-specific content already exists.
- Business Service queues the MCP `legal_case_intelligence_faithfulness_judge` tool after summary completion.
- Both deterministic and judge findings are stored in `vertical_legal_intelligence_observations`.
- Judge job workflow state is stored in `vertical_legal_intelligence_judge_jobs`.
- Rule definitions live in Mongo `vertical_legal_intelligence_rules`; YAML is bootstrap only.
- The judge never delays completion, rewrites the brief, decides persistence, or becomes a source of court truth.

Where to inspect or change:

| Concern | Code location |
| --- | --- |
| Intelligence facade | `om-insights-business-service/services/verticals/legal/intelligence/service.py` |
| Rule registry and interpreter | `om-insights-business-service/services/verticals/legal/intelligence/rules/` |
| Observation writer and candidates | `om-insights-business-service/services/verticals/legal/intelligence/observations/` |
| Faithfulness judge CE payload/parser/jobs | `om-insights-business-service/services/verticals/legal/intelligence/judges/` |
| Schema recovery ladder | `om-insights-business-service/services/verticals/legal/matters/summary/schema_recovery/` |
| Summary worker observer hook | `om-insights-business-service/services/verticals/legal/matters/summary/worker/legal_intelligence_observer.py` |
| Async judge dispatch | `om-insights-business-service/services/verticals/legal/matters/summary/worker/judge_dispatch.py` |
| MCP judge tool seed | `om-insights-mcp-servers/scripts/tool_catalog/tools/10_legal_case_intelligence_faithfulness_judge.json` |
| MCP schema repair tool seed | `om-insights-mcp-servers/scripts/tool_catalog/tools/11_legal_case_intelligence_schema_repair.json` |

Production intelligence-QA review for 1,000 briefs:

| Metric | Why it matters | Action if bad |
| --- | --- | --- |
| Summary schema retry/recovered/unrecoverable rate | Shows prompt or tool schema fragility. | Fix MCP prompt/schema or BS parser fixtures; do not raise retry counts casually. |
| High-severity observation rate | Shows unsafe brief wording or source overstatement. | Inspect findings by rule/judge type before prompt changes. |
| Judge job created/deduped/skipped-stale count | Shows whether async judge work is useful or wasting tokens. | Tune dedupe/staleness or disable judge until the queue is healthy. |
| Judge unavailable/invalid rate | QA layer may be unreliable or too slow. | Tune CE timeout/tool schema; do not fail summaries. |
| Repeated unsupported IA/statute/disposal findings | CE or packet lacks a stable guardrail. | Add curated source evidence or a narrow deterministic template. |
| Repeated false-positive findings | Rule/judge prompt is noisy. | Disable/demote Mongo rule or tighten judge prompt/schema. |
| Observations never reviewed | Learning loop is becoming dead telemetry. | Add a 30-day review cadence before adding more rules. |

Promotion rule:

1. Confirm repeated examples from real matters or one strong court-family cluster.
2. Decide whether the fix belongs in trusted facts, source view, source ledger, intelligence packet, prompt, or rule template.
3. Add fixtures for the positive pattern and at least one counterexample.
4. Promote the Mongo rule to observe/warn only after review. Enforcement remains out of scope unless explicitly redesigned.

What not to do:

- Do not send raw court payloads, source context, previous summaries, or research into the schema repair tool.
- Do not let schema repair add legal analysis. It can fix shape only.
- Do not put observations into KB.
- Do not feed judge findings back into prompts automatically.
- Do not promote a judge finding directly into `court_record_facts`.
- Do not make Angular decide faithfulness or source support.
- Do not normalize search results into `court_record_facts`.
- Do not make Angular decide if data is fresh.

## Problem 2 Review: Lean Court Facts

The locked invariant:

```text
If a provider field is not proven enough for top-line UI, it stays out of court_record_facts.
```

Current shape:

- `court_record_facts` is the only top-line provider-owned fact contract.
- Raw payload and evidence families remain available for AI, summaries, QA, and source inspection.
- `normalized_payload` is lean and does not contain broad legacy import drafts.
- `next_date` fails closed when status/date/history evidence is unsafe.
- Tribunal fallback is targeted, not broad block merging.
- Null facts are hidden in UI rather than rendered as missing-data apologies.

Current `court_record_facts` fields:

| Field | Rule |
| --- | --- |
| `cnr_number` | Provider CNR. |
| `case_status` / `case_status_label` | Provider status plus enum label when available. |
| `petitioners` / `respondents` | Provider arrays only. |
| `case_type` / `case_type_label` | Provider type plus enum label when available. |
| `court_name` / `court_code` | Direct court name, targeted tribunal fallback, enum court label fallback. |
| `filing_number` | Explicit provider filing number. |
| `registration_date` / `registration_number` | Explicit provider registry fields. |
| `case_number` | Explicit case number only. No registration-number fallback. |
| `filing_date` | Explicit provider filing date. |
| `first_hearing_date` / `last_hearing_date` | Explicit fields only. Timeline is the history surface. |
| `decision_date` | Explicit terminal date. |
| `next_date` | Strict lifecycle/date gate only. |
| `advocates` | Petitioner advocates only in current contract. |
| `judges` | Explicit judge array. |
| `title` | Display helper from parties. Not a court-reported fact. |

Where to inspect or change:

| Concern | Code location |
| --- | --- |
| Raw Case Detail block access | `om-insights-business-service/services/verticals/legal/providers/ecourts_india/payload_view.py` |
| Trusted fact extraction | `om-insights-business-service/services/verticals/legal/providers/ecourts_india/court_record_facts.py` |
| Next-date and hearing-date gates | `om-insights-business-service/services/verticals/legal/providers/ecourts_india/date_policy.py` |
| Lean normalized payload | `om-insights-business-service/services/verticals/legal/providers/ecourts_india/normalized_payload.py` |
| Source refs and provenance | `om-insights-business-service/services/verticals/legal/providers/ecourts_india/source_index.py` |
| Evidence families for AI/detail | `om-insights-business-service/services/verticals/legal/providers/ecourts_india/evidence.py` and related provider modules |
| Matter update mapping | `om-insights-business-service/services/verticals/legal/sync/diffing.py` |
| UI rendering | `om-insights-ui/src/app/verticals/legal/pages/` and `om-insights-ui/src/app/verticals/legal/models/legal-matter.model.ts` |

Production pattern mining for 1,000 imports:

| Question | How to answer |
| --- | --- |
| Which facts are often null by court family? | Aggregate `normalized_payload.court_record_facts` null rates by `court_code`, `case_type`, and status. |
| Are nulls honest or caused by missing source paths? | Compare null fields against raw payload paths in the same snapshots. |
| Which `next_date` values were withheld? | Count date-policy reason codes by status and court family. |
| Did tribunal fallback cover all tribunal-like payloads? | Find raw payloads with non-empty `*CaseData` siblings and missing direct court/case identity. |
| Are enum labels missing despite raw codes? | Compare payload-local `descriptions.enumLookup` and future enum cache candidates. |
| Are advocates incomplete for respondent-side lawyers? | Measure petitioner and respondent advocate arrays separately before changing UI copy. |

Promotion rule for adding a new field to `court_record_facts`:

1. Prove the raw source path across a diverse sample, not repeated snapshots of one CNR.
2. Prove failure modes. Terminal dates, stale listings, code-like court names, and free-form case categories are examples.
3. Add a narrow extraction rule with source refs.
4. Add tests with positive and negative payloads.
5. Keep null behavior boring in Angular.
6. Only then add UI display.

Threshold guidance:

| Candidate field | Minimum evidence before promotion |
| --- | --- |
| P0 identity fact | High coverage across court families, stable source path, low semantic ambiguity. |
| P1 detail fact | Strong explicit source path, UI can hide nulls, no legal conclusion. |
| P2 secondary surface | Stable within applicable cases, not shown as top-line urgency. |
| P3 evidence/AI only | Useful raw family but variable, sparse, or context-dependent. |

What not to do:

- Do not add dozens of aliases because one court used a new key once.
- Do not derive current stage/purpose from hearing-history labels.
- Do not show old/past `nextHearingDate` as "last reported listed date" in v1.
- Do not turn AI or order summaries into court facts.
- Do not make absence look like product failure unless the field is contractually required.

## Problem 3 Review: Canonical Raw-Source Diff

The locked invariant:

```text
Change detection compares canonical raw-source views, not normalized rows or the stored matter document.
```

Current shape:

- Import confirm initializes the raw snapshot baseline.
- Check for updates refreshes Case Detail, stores a fresh source snapshot, and diffs against `last_diffed_court_snapshot_id`.
- If baseline raw is unavailable, it resets baseline without creating false signals.
- Source view hash skips full diff when source meaning has not changed.
- Raw payload hash fast-path skips source-view build when canonical raw meaning is identical.
- Change signals come from classified source deltas.
- Matter fields still update from `court_record_facts`.
- Older snapshots are compacted so raw storage stays bounded.
- Lawyers see a deterministic `refresh_summary.headline`, not a raw diff table.

Where to inspect or change:

| Concern | Code location |
| --- | --- |
| Canonical source view builder | `om-insights-business-service/services/verticals/legal/providers/ecourts_india/source_view.py` |
| Known provider keys and transport noise | `om-insights-business-service/services/verticals/legal/providers/ecourts_india/source_view_rules.py` |
| Raw-source diff and materiality | `om-insights-business-service/services/verticals/legal/sync/source_diff.py` |
| Refresh orchestration, baseline, compaction | `om-insights-business-service/services/verticals/legal/sync/refresh.py` |
| Refresh headline | `om-insights-business-service/services/verticals/legal/sync/refresh_summary.py` |
| Change signal severity/action hints | `om-insights-business-service/services/verticals/legal/policies/change_signal_evaluator.py` |
| Snapshot repository | `om-insights-business-service/repositories/verticals/legal/matters/court_records/court_snapshot_repository.py` |
| Matter baseline fields | `om-insights-business-service/models/verticals/legal/matter.py` |
| Angular refresh toast | `om-insights-ui/src/app/verticals/legal/pages/legal-matter-detail/legal-matter-detail.component.ts` |

Canonical source view promotion rule:

1. If a new raw block is legally meaningful but not top-line UI truth, add or improve a source-view family.
2. Define a stable identity key before creating any review signal.
3. Ignore provider metadata, request IDs, scrape timestamps, object key order, whitespace churn, and presigned URL query churn.
4. Preserve duplicates deterministically when identity collides.
5. Unknown complex blocks should become `unmapped_provider_blocks` QA candidates, not lawyer-visible updates.
6. Bump `SOURCE_VIEW_VERSION` only when source-view semantics change enough that old hashes should no longer compare as the same view.

Identity-key standard:

| Family | Stable identity basis |
| --- | --- |
| Court facts | `fact:{field_name}` |
| Hearing history | Completed date plus purpose, judge, and business text hash; fallback source record hash. |
| Business-on-date | Business date plus business text hash and next date; fallback source record hash. |
| Orders | Base PDF filename; fallback order date plus type/description hash. |
| Order files | Base PDF filename; fallback markdown/PDF hash. |
| Applications/IAs | `regNo`; fallback particular, filed-by, and filing date. |
| Process/service | Process id; fallback date, title, and recipient hash. |
| Notices | Notice id/number; fallback source text, party, and date. |
| Filed documents | Document id/name plus filing date; fallback source record hash. |
| Registry defects/status | Defect id or status type; fallback source text hash. |
| Connected/lower court/caveat/criminal context | Court/case/FIR/caveat identifiers where present; fallback source record hash. |
| Cause list entries | Listing date, court number, listing number, and judge hash; fallback source record hash. |

Production diff review for 1,000 refreshes:

| Metric | Why it matters | Action if bad |
| --- | --- | --- |
| Raw hash unchanged rate | High rate means provider returns stable payloads; fast path is valuable. | Keep fast path, focus review on changed cases. |
| Source hash changed but no review signals | Shows quiet normalization or non-lawyer changes. | Verify noise filtering is not hiding real legal events. |
| Review signals per matter refresh | Spam hurts lawyer trust. | Tighten family materiality or identity keys. |
| Duplicate identity collision count | Bad identity keys create false new-record signals. | Add better primary identity or duplicate handling tests. |
| Removed-record deltas | Provider omissions are common. | Keep removals quiet unless trusted top-line fact cleared. |
| `qa_pattern_candidate` count | New raw families or unmapped shapes are appearing. | Audit corpus and promote only stable families. |
| Baseline reset count | Raw compaction or data deletion removed diff history. | Adjust retention before this becomes common. |

Production diff review for 10,000 refreshes:

- Build dashboards by family, materiality, court code, case type, and source-view version.
- Sample every signal kind with high volume and every signal kind with high lawyer dismissal rate.
- Review `unmapped_provider_blocks` weekly until the top recurring families are either promoted or explicitly ignored.
- Use false-positive signals to improve `source_diff.py`, not Angular.
- Use hash churn to improve `source_view.py` canonicalization, not materiality rules.
- Split `source_view.py` into a package if it grows past about 1,000 lines or a second provider needs similar canonicalization.

What not to do:

- Do not use raw array index as identity.
- Do not store full source views forever. They are deterministic from raw payload plus source-view version.
- Do not store unlimited raw snapshots for active matters.
- Do not create user signals for records that disappeared from provider payloads, except trusted top-line clears.
- Do not update the diff baseline based on lawyer review state. Baseline is last successful source diff.

## Problem 4 Review: Meaningful Brief Source Ledger

The locked invariant:

```text
The matter intelligence brief refreshes when the brief may now tell a stale or incomplete story, not when any stored field changes.
```

Current shape:

- Source ledger source types are intentionally narrow: `court_snapshot`, `uploaded_document`, `lawyer_note`, `hearing_outcome`, and `representation_context`.
- `source_hash` records full known source state.
- `change_relevant_hash` excludes display-only noise such as document title churn.
- Document processing enrichment is based on processing state plus chunk count in v1. Chunk-content hashing is future work.
- Matter note hashing ignores whitespace-only and casing-only edits, but treats every other edit as potentially meaningful.
- Lawyer-logged post-hearing outcomes are first-class source events.
- Linking a document to a matter, timeline event, or obligation proof changes document context and can refresh the brief.
- Reviewing a change signal is not a source event. The source changed when the court/provider record changed, not when the lawyer read it.
- `brief_source_status` is backend-owned. Angular renders the status and headline without deciding materiality.
- One user-facing action exists: `Update brief`. Lawyers do not choose between refresh and research.
- `Update brief` appears only when Business Service decides the source delta is substantial enough for a full brief rewrite.
- Substantial refreshes use `research_policy = bounded_research` automatically. Authority lookup may enrich the brief, but authority lookup failure must not fail the material brief update.
- Court/provider changes update factual surfaces such as Case at a glance, Timeline, and court update panels. In v1 they do not create brief-update pressure by themselves.
- Same-import provider order text settling or becoming searchable is part of the initial import lifecycle. It should not show as a later source change or user-facing update demand.

Substantial brief-update policy:

| Source movement | V1 decision |
| --- | --- |
| Representation context changed | Always eligible |
| Checked material removed | Always eligible |
| Later lawyer-linked searchable `order`, `pleading`, or `evidence` document added or changed | Eligible by itself |
| Other searchable uploaded document | Score 2 |
| Lawyer hearing outcome | Score 2 |
| Lawyer note | Score 1 |
| Score threshold | `brief_update_score >= 7` |
| Court/provider snapshot/date/status change alone | Not eligible |
| First-import provider order text settling or ready | Not eligible |
| Document text still pending | `brief_source_status = source_text_pending`, no update action |

Where to inspect or change:

| Concern | Code location |
| --- | --- |
| Source fingerprint rules | `om-insights-business-service/services/verticals/legal/matters/source_context/fingerprint.py` |
| Active source collection | `om-insights-business-service/services/verticals/legal/matters/source_context/collector.py` |
| Source delta classification | `om-insights-business-service/services/verticals/legal/matters/source_context/delta_classifier.py` |
| Brief update eligibility | `om-insights-business-service/services/verticals/legal/matters/source_context/brief_update_policy.py` |
| Brief-source headline | `om-insights-business-service/services/verticals/legal/matters/source_context/headline.py` |
| Source packet orchestration | `om-insights-business-service/services/verticals/legal/matters/source_context/packet_builder.py` |
| Source-ref resolution | `om-insights-business-service/services/verticals/legal/matters/source_context/source_ref_resolver.py` |
| User-action ledger writes | `om-insights-business-service/services/verticals/legal/matters/lifecycle/source_recording.py` |
| Ledger persistence | `om-insights-business-service/repositories/verticals/legal/matters/source_ledger/matter_source_ledger_repository.py` |
| Brief refresh/status API | `om-insights-business-service/services/verticals/legal/matters/summary/request/workflow.py` and `summary/request/refresh_status.py` |
| Research enrichment behavior | `om-insights-business-service/services/verticals/legal/matters/summary/worker/research.py` |
| Angular brief/list/status display | `om-insights-ui/src/app/verticals/legal/components/matter-intelligence-brief/` and `om-insights-ui/src/app/verticals/legal/pages/` |

Production source-ledger review for 1,000 matters:

| Metric | Why it matters | Action if bad |
| --- | --- | --- |
| `brief_update_available` but lawyer never updates | Likely false positives or low-value signals. | Sample by `brief_update_reason_codes`, source type, and score; tighten `brief_update_policy.py`, `delta_classifier.py`, or `fingerprint.py`. |
| Brief refreshed but output had no meaningful accepted change | Confirmed false positive. | Add deterministic normalization for the repeated noise pattern. |
| Support says brief was stale while `brief_source_status = clean` | Missed refresh. | Add a source type, context edge, or fingerprint field. |
| `evidence_pending` never clears | Document processing status or chunk-count reconciliation is incomplete. | Fix source reconciliation or File Processing completion metadata. |
| Title-only document changes create refreshes | Display noise leaked into `change_relevant_hash`. | Move that field to `display_hash` only. |
| Same source change queues repeated pending summaries | Delta hash includes volatile values. | Update `delta_classifier.py` stable delta hash projection. |
| Removed-source deltas are frequent | Users may be relinking before a brief covers material or documents are being hidden. | Confirm whether covered-source removal policy is too broad. |

Promotion rule for adding a new source type:

1. Prove the source can change what the intelligence brief should say.
2. Define identity, content, context, processing, and display fingerprint pieces.
3. Decide which fields are refresh-relevant and which are quiet metadata.
4. Add collector support only where the source is active for that matter.
5. Add resolver support so source refs are user-facing.
6. Add tests for added, changed, removed, quiet, and policy-reclassified cases.
7. Keep Angular unchanged unless Business Service exposes a new status or headline.

Fingerprint tuning rule:

| Production evidence says... | Change here |
| --- | --- |
| Same evidence keeps creating refreshes | Normalize the repeated noise in `fingerprint.py` or stable delta hashing in `delta_classifier.py`. |
| Meaningful document text became available but status stayed clean | Improve document processing metadata, then `fingerprint.py` processing hash. |
| Hearing outcome edits are missed | Add fields to `hearing_outcome_fingerprint`. |
| Document role/link context is missed | Update `collector.py` document contexts and document `context_hash`. |
| Brief refresh copy is anxious or legally assertive | Update `headline.py` and Angular copy, not source materiality. |
| Source refs are hard to understand | Update `source_ref_resolver.py`. |

File Processing completion event expectation:

- Today, Legal source reconciliation is lazy. Matter detail, brief status, and brief refresh paths can notice that a linked document moved from processing to searchable.
- Future FP work should add an authenticated completion/failure callback or event to BS after FP updates the document record.
- The event payload should be document-state only: `business_id`, `document_id`, `status`, `processing_mode`, `chunks_count`, `processed_at`, and safe failure classification.
- BS should map the document to linked Legal matters and call the existing Legal source-ledger reconciliation path. That is where `evidence_pending`, `processing_enriched`, and `brief_update_available` are decided.
- FP must not decide Legal brief materiality, import Legal modules, or mutate `vertical_legal_*` collections.

What not to do:

- Do not track obligation completion, tags, practice area, or client workspace metadata as source evidence.
- Do not treat every note typo as quiet. In legal work, one digit or one word can matter.
- Do not query chunk contents during v1 reconciliation. Use status plus chunk count until File Processing has a durable content fingerprint.
- Do not let Angular inspect source deltas or decide whether a brief is stale.
- Do not reintroduce separate `Include research`, `refresh_research`, or `manual_research_refresh` paths. Authority lookup is bounded enrichment inside the one `Update brief` action.
- Do not label policy reclassification as a court change or new material.
- Do not add an append-only event ledger unless audit requirements prove the active-source ledger is insufficient.

## Production Corpus Audit Jobs

These jobs do not need to exist as permanent product workflows on day one. They are the analysis shape future agents should run against Mongo exports or read-only analytics.

### Import Freshness Audit

Input collections:

- `vertical_legal_court_snapshots`
- `vertical_legal_matters`

Questions:

- How many import refresh requests reached ready state?
- Which provider errors dominate?
- Which courts have slow refresh readiness?
- How often does search candidate disagree with ready Case Detail?
- Did any confirmed matter lack `provider_transport.import_freshness == refreshed_case_detail`?

After Problem 11.1, this audit assumes `refreshed_case_detail` is freshness-proven by `dateModified` advancement or canonical source-view change. A fetch-successful but unproven Case Detail must stay in the refresh-request lifecycle.

If the last answer is non-zero, stop feature work and fix import trust first.

### Court Facts Coverage Audit

Input:

- Latest active matter source snapshots.
- `normalized_payload.court_record_facts`.
- raw payload `data.courtCaseData`, sibling `*CaseData` blocks, and `descriptions.enumLookup`.

Questions:

- Field presence by court code, state, case type, and status.
- Top null fields by court family.
- Raw fields available but not normalized.
- `next_date` withheld reasons by status.
- Direct vs tribunal vs enum source for court name.
- Case number source distribution.

Output:

- Do not generate automatic code changes.
- Produce candidate pattern notes with raw paths, counts, counterexamples, and proposed target file.

### Source View Hash And Signal Audit

Input:

- Snapshot `raw_payload_hash`, `source_view_hash`, `source_view_version`, `source_diff_summary`.
- Change signals by `change_kind`, `reason_codes`, `resolution_key`, and review/dismissal state.

Questions:

- Which families cause the most hash churn?
- Which signal kinds are often dismissed?
- Which source families produce repeated duplicate signals?
- Which `qa_pattern_candidate` families recur?
- Which source-view version changed signal volume?

Output:

- Canonicalization fixes go to `source_view.py` or `source_view_rules.py`.
- Materiality fixes go to `source_diff.py`.
- Lawyer-copy fixes go to `refresh_summary.py`, `change_signal_evaluator.py`, or Angular display code.

### Brief Source Ledger Audit

Input:

- `vertical_legal_matter_source_ledger`
- `vertical_legal_matter_ai_summaries`
- `vertical_legal_matters.brief_source_status`
- Summary refresh requests, accepted patches, failed/ignored refreshes, and support reports.

Questions:

- Which change classes most often produce ignored refresh recommendations?
- Which change classes most often produce refreshed briefs with no meaningful accepted difference?
- Which stale-brief complaints happened while `brief_source_status` was `clean`?
- Which documents stay in `evidence_pending` after File Processing says they are complete or failed?
- Which source types produce repeated identical pending rows?

Output:

- False-positive fixes go to `fingerprint.py`, `delta_classifier.py`, or `headline.py`.
- Missed-source fixes go to `collector.py`, `fingerprint.py`, and `source_ref_resolver.py`.
- File Processing readiness gaps should be documented in the File Processing playbook before adding Business Service workarounds.
- Keep the loop QA/manual in v1. Automate later using refresh-rate, ignored-refresh, accepted-patch, and support-report ratios by change class.

## Exact Change Routing

Use this table before editing. Most future bugs will be caused by changing the wrong layer.

| If production evidence says... | Change here | Do not change here |
| --- | --- | --- |
| Import preview is stale or saveable before refresh | `court_records/import_refresh.py`, `import_confirm.py`, import models/tests | Angular freshness inference |
| CNR validation rejects valid observed CNRs | BS import model and Angular validation together | Provider adapter only |
| A safe UI fact is missing despite stable raw path | `court_record_facts.py`, `source_index.py`, tests | Angular aliases |
| A UI fact is sometimes wrong | `court_record_facts.py` or `date_policy.py` gate | UI copy masking |
| A new raw family matters for diff but not top-line UI | `source_view.py`, `source_view_rules.py`, `source_diff.py` | `court_record_facts.py` |
| Source hash changes on provider noise | `source_view.py` canonicalization or `source_view_rules.py` transport ignores | Signal severity |
| Too many lawyer-visible signals | `source_diff.py` materiality, identity keys, dedupe | Hide signals in Angular |
| Refresh summary is confusing | `refresh_summary.py` and maybe Angular toast copy | Raw diff response shape |
| Intelligence brief refresh is noisy | `source_context/fingerprint.py`, `delta_classifier.py`, `headline.py` | Angular stale-brief inference |
| Intelligence brief misses source changes | `source_context/collector.py`, `fingerprint.py`, `source_ref_resolver.py` | CE prompt-only fixes |
| Linked document becomes searchable but matter remains `evidence_pending` | BS document-processing callback/handler plus Legal source reconciliation; FP emits completion/failure state only | FP mutating Legal source-ledger rows or Angular polling source deltas |
| Bulk refresh is needed | Legal sync worker/orchestration and provider adapter port | Import preview route |
| Enums are stale or missing | Backend enum reference cache and source-indexed labels | Angular enum endpoint calls |
| Cause-list evidence is needed | New listing-evidence contract | `court_record_facts.next_date` shortcut |

## Review Cadence

After 1,000 imports:

- Run import freshness audit.
- Run court facts coverage audit.
- Review the top 20 null clusters by court family.
- Review all `qa_pattern_candidate` source families.
- Confirm no cached Case Detail became importable.

After 5,000 imports:

- Add corpus-shaped tests for the top repeated new provider shapes.
- Review source-view identity collisions.
- Review signal false positives through lawyer dismissals and QA labels.
- Decide whether respondent advocates or other secondary fields need explicit UI treatment.

After 10,000 imports:

- Design bulk refresh orchestration with provider rate limits and credits.
- Decide whether live enum cache should be productized.
- Decide whether cause list becomes separate listing evidence.
- Split `source_view.py` if it is no longer reviewable as one file.
- Revisit whether stage/purpose can return with source-backed, non-assertive UI copy.

After 10,000 matter brief refreshes:

- Review ignored-refresh and accepted-patch ratios by source change class.
- Decide whether File Processing should persist a document content fingerprint that replaces the current status-plus-chunk-count proxy.
- Decide whether FP completion/failure callbacks have reduced stale `evidence_pending` time enough, or whether BS needs an outbox-backed reconciliation retry queue.
- Decide whether source ledger needs durable event history or whether active-source state remains enough.
- Promote repeated source-ledger rules into `.ai-playbooks/bs-vertical-depth-lld.md` only after they prevent repeated implementation mistakes.

## Signoff Lens

Current comfort level after Problems 1, 2, 3, and 4:

| Lens | Assessment |
| --- | --- |
| Trust architecture | Strong. Unknowns fail closed. |
| Indian legal workflow fit | Good for import and refresh truth. Still missing richer sparse-data UX. |
| Provider reality | Aligned with refresh, Case Detail, enums, cause list, bulk refresh, and gotchas. |
| N-court scalability | Architecturally solid, empirically unfinished. It will not confidently show wrong facts, but some courts may look sparse. |
| Maintainability | Acceptable now. Watch `source_view.py` size and split once evidence justifies it. |
| UI thinness | Good. Angular renders backend-owned facts and summaries. |
| Storage | Bounded by latest active snapshots plus compaction. Needs monitoring once refresh volume grows. |
| Brief source ledger | Much better. Still empirically unfinished until real users reveal false-positive and missed-refresh patterns. |
| Biggest remaining product risk | "Empty looks broken" for sparse courts, and "brief refresh available" becoming noisy if document processing metadata is weak. These are product-quality risks, not reasons to weaken source truth. |

Recommendation: continue to the next problem after this review unless the next problem depends directly on bulk refresh, cause-list listing evidence, enum reference caching, or File Processing content fingerprints.
