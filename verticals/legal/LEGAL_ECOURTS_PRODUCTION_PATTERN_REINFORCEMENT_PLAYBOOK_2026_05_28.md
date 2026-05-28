# Legal eCourts Production Pattern Reinforcement Playbook

Date: 2026-05-28

Status: current reference for Problems 1, 2, and 3. This is not `.ai-playbooks` law unless promoted with explicit approval.

Audience: Legal product, Business Service engineers, UI engineers, QA, and future agents.

Primary repos:

- `om-insights-business-service`
- `om-insights-ui`
- `ominsights-docs`

## Why This Exists

Problems 1, 2, and 3 created the first real trust spine for Legal court data:

```text
Problem 1: import preview must refresh before anything can be saved.
Problem 2: UI and persisted matter fields read only lean trusted court facts.
Problem 3: refresh change detection compares canonical raw-source views, not lossy normalized matter rows.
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
| Import preview orchestration | `om-insights-business-service/services/verticals/legal/matters/court_import/import_refresh.py` |
| Confirm freshness guard | `om-insights-business-service/services/verticals/legal/matters/court_import/import_confirm.py` |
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

## Exact Change Routing

Use this table before editing. Most future bugs will be caused by changing the wrong layer.

| If production evidence says... | Change here | Do not change here |
| --- | --- | --- |
| Import preview is stale or saveable before refresh | `court_import/import_refresh.py`, `import_confirm.py`, import models/tests | Angular freshness inference |
| CNR validation rejects valid observed CNRs | BS import model and Angular validation together | Provider adapter only |
| A safe UI fact is missing despite stable raw path | `court_record_facts.py`, `source_index.py`, tests | Angular aliases |
| A UI fact is sometimes wrong | `court_record_facts.py` or `date_policy.py` gate | UI copy masking |
| A new raw family matters for diff but not top-line UI | `source_view.py`, `source_view_rules.py`, `source_diff.py` | `court_record_facts.py` |
| Source hash changes on provider noise | `source_view.py` canonicalization or `source_view_rules.py` transport ignores | Signal severity |
| Too many lawyer-visible signals | `source_diff.py` materiality, identity keys, dedupe | Hide signals in Angular |
| Refresh summary is confusing | `refresh_summary.py` and maybe Angular toast copy | Raw diff response shape |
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

## Signoff Lens

Current comfort level after Problems 1, 2, and 3:

| Lens | Assessment |
| --- | --- |
| Trust architecture | Strong. Unknowns fail closed. |
| Indian legal workflow fit | Good for import and refresh truth. Still missing richer sparse-data UX. |
| Provider reality | Aligned with refresh, Case Detail, enums, cause list, bulk refresh, and gotchas. |
| N-court scalability | Architecturally solid, empirically unfinished. It will not confidently show wrong facts, but some courts may look sparse. |
| Maintainability | Acceptable now. Watch `source_view.py` size and split once evidence justifies it. |
| UI thinness | Good. Angular renders backend-owned facts and summaries. |
| Storage | Bounded by latest active snapshots plus compaction. Needs monitoring once refresh volume grows. |
| Biggest remaining product risk | "Empty looks broken" for sparse courts. This is a UX/product explanation problem, not a normalization trust failure. |

Recommendation: move to Problem 4 after this review unless Problem 4 depends directly on bulk refresh, cause-list listing evidence, or enum reference caching.

