# Legal eCourts Raw To Normalized UI SOT Evidence

Version: 0.1
Last updated: 2026-05-28
Status: Evidence-backed design input for Problem 2; not implementation law until promoted to `.ai-playbooks/`
Audience: OmInsights Legal product, Business Service engineers, UI engineers, QA
Primary repos: `om-insights-business-service`, `om-insights-ui`

Note: this is a historical evidence note. The corpus was originally inspected in
the legacy `vertical_legal_court_imports` collection. Problem 7 renamed current
runtime snapshot storage to `vertical_legal_court_snapshots` and exported the
raw payload learning corpus before dropping disposable pre-prod test rows.

## What This Is

This document captures the evidence for redesigning eCourts India normalization so the Angular UI treats the normalized payload as its source of truth without showing guessed or weakly inferred facts.

The product standard for Problem 2 is:

```text
Raw provider Case Detail
  -> deterministic Business Service normalization
  -> small high-confidence UI payload
  -> full raw/source evidence retained for AI, summaries, inspection, and later enrichment
```

The UI should not display a field merely because the provider sent a similarly named alias. If the Business Service cannot prove a field through a stable source path and a safe rule, the normalized UI field should be `null`, omitted, or shown only in an evidence/detail surface with neutral copy.

## Non-Goals

- This is not a migration plan for historical data. The Legal product is still pre-production with test data only.
- This is not a full rewrite plan for the normalizer. It is the trust evidence needed before the implementation design.
- This does not claim complete coverage of all Indian courts, tribunals, or provider payload variants.
- This does not turn provider or AI data into legal advice. It defines display trust only.

## Sources Used

| Source | What It Proves | Limit |
| --- | --- | --- |
| MongoDB `business-service.vertical_legal_court_imports` aggregate pass on 2026-05-28 | Historical corpus shape, field coverage, repeated snapshot behavior, normalized-vs-raw mismatch | 283 snapshots but only 87 unique CNRs; not a representative national corpus; current runtime storage is `vertical_legal_court_snapshots` |
| Current Business Service normalizer files under `om-insights-business-service/services/verticals/legal/providers/ecourts_india/` | Current extraction behavior, alias breadth, source-index behavior, current risk points | Code behavior may differ from already stored old snapshots |
| eCourtsIndia partner docs at `https://ecourtsindia.com/api/docs` | Provider-documented Case Detail, Search, Refresh, Enum Reference, date format, order text, acts/sections limitations | Third-party partner API docs, not official e-Committee docs |
| Official eCourts Services app help/FAQ at `https://services.ecourts.gov.in/App/apphelp.html` and `https://services.ecourts.gov.in/App/appfaq.html` | Official product semantics: case search opens complete case history; saved cases can refresh latest details; Case History includes core court details | Official UI help, not a machine-readable schema |
| Other-agent corpus analysis provided by the user | Independent corroboration for many counts and next-date trap | Re-verified core numbers here where practical; item-level differences are noted |

## Corpus Boundary And Bias

The current Mongo corpus is useful but biased.

| Measure | Verified Count |
| --- | ---: |
| Total court-import snapshots | 283 |
| Unique CNRs | 87 |
| Snapshots with `raw_payload.data.courtCaseData` | 283 |
| Snapshots with `raw_payload.data.tribunalCaseData` | 42 |
| Snapshots with `raw_payload.data.descriptions` | 283 |
| Snapshots with `raw_payload.data.files` | 283 |
| Snapshots with `raw_payload.data.caseAiAnalysis == null` | 283 |

The unspoken truth: snapshot count is not court coverage. Multiple snapshots for the same CNR inflate confidence if we read them as independent cases. Any "100%" statement below means "100% of this corpus", not "guaranteed across India."

## Provider-Documented Shape

The provider documents Case Detail as the complete CNR-level response and shows the important raw families we see in Mongo:

- `courtCaseData` with identity, parties, advocates, status, dates, history, orders, IAs, lower-court/tagged matter style data.
- `historyOfCaseHearings` where `businessOnDate` is the completed hearing/event date and `hearingDate` is commonly the next listed date from that event.
- `businessOnDateEntries` with richer daily proceeding text, next purpose, next hearing date, and side appearance text.
- `files.files[].markdownContent` as full order text; provider docs explicitly warn it is full order text, not a stub.
- `descriptions.enumLookup` for code-to-label mappings such as `caseType`, `caseStatus`, and `courtCode`.
- `caseAiAnalysis`, which is present in our corpus but null for all 283 snapshots.

The provider also documents:

- Search results are lighter discovery records and do not include a case-title field; display titles are constructed from party arrays.
- Refresh is asynchronous and Case Detail should be fetched after the refresh window.
- Enum Reference is live metadata and includes keys such as `caseStatus`, `caseType`, `courtCode`, and `courtType`.
- Date response fields use `YYYY-MM-DD`, while datetime fields include timezone suffixes.
- `actsAndSections` search/filter coverage is limited and exact-format dependent; absence in Case Detail should not become a UI warning.

The official eCourts Services app help aligns with this mental model: search opens complete case history, the detail screen has Case Details, Case Status, parties/advocates, Case History, and Orders, and saved cases expose Refresh to update latest case details.

## Raw Payload Reliability Matrix

### Rock-Solid In This Corpus

These fields are present in all 283 snapshots and should be eligible for the UI SOT after basic type/format validation and source indexing.

| Normalized Field | Primary Raw Source | Mongo Evidence | UI Trust Decision |
| --- | --- | ---: | --- |
| `cnr_number` | `courtCaseData.cnr` | 283/283 snapshots, 87/87 CNRs | P0. Display as the durable court identifier. Validate as 16 characters with a 6-character court establishment code and 10-digit case/year suffix. |
| `case_status` | `courtCaseData.caseStatus` | 283/283 | P0. Display code or provider enum label. Do not infer from stage/purpose text. |
| `petitioners` | `courtCaseData.petitioners` | 283/283 arrays | P0. Preserve provider spelling exactly. |
| `respondents` | `courtCaseData.respondents` | 283/283 arrays | P0. Preserve provider spelling exactly. |
| `case_type` | `courtCaseData.caseType` plus enum label | 283/283 codes; enum label present 283/283 | P0. Display code and/or provider label from `descriptions.enumLookup.caseType`. |
| `filing_number` | `courtCaseData.filingNumber` | 283/283 | P0/P1. Good identity metadata. |
| `registration_date` | `courtCaseData.registrationDate` | 283/283 | P0/P1. Good registry metadata. |
| `cnr_court_code` | `courtCaseData.cnrCourtCode` | 283/283; enum court label 283/283 | P0 evidence. Useful for court identity and source indexing. |

### Strong But Not Universal

These should be normalized when present, but the UI must tolerate absence without looking broken.

| Normalized Field | Primary Raw Source | Mongo Evidence | UI Trust Decision |
| --- | --- | ---: | --- |
| `registration_number` | `courtCaseData.registrationNumber` | 279/283 snapshots | P1. Display as registration number, not as case number. |
| `filing_date` | `courtCaseData.filingDate` | 272/283 snapshots, 83/87 CNRs | P1. Display when present. |
| `case_number` | `courtCaseData.caseNumber`; tribunal fallback below | 203/283 from `courtCaseData`, 42/283 from `tribunalCaseData` | P1. Do not silently replace with `registrationNumber`. |
| `court_name` | `courtCaseData.courtName`; tribunal and enum fallback below | 203/283 direct, 42/283 tribunal, 283/283 enum court labels | P0 identity, but only if source path is explicit. |
| `first_hearing_date` | `courtCaseData.firstHearingDate` | 211/283 snapshots | P1. Display when present. |
| `last_hearing_date` | `courtCaseData.lastHearingDate`; tribunal fallback when direct | 196/283 direct plus tribunal availability | P1. Prefer explicit provider field. Be cautious deriving from history. |
| `judges` | `courtCaseData.judges` | 241/283 snapshots, 75/87 CNRs | P2. Display when present; not expected for all tribunal snapshots. |
| `petitioner_advocates` | `courtCaseData.petitionerAdvocates` | 256/283 snapshots, 80/87 CNRs | P2. Display when present. |

### Dangerous Without Gates

| Field | Raw Source | Evidence | Risk |
| --- | --- | --- | --- |
| `next_date` | `courtCaseData.nextHearingDate` and hearing-history next fields | 243/283 raw next dates; only 45 pending snapshots are future or within 7 days of 2026-05-28 | The raw field can mean next listing, stale last-known listing, or terminal/disposal date depending on status. |
| `stage` / `current_purpose` | `stageOfCase`, `purpose`, `purposeOfListing`, current code aliases | Fragmented and court-staff-entry dependent | Looks authoritative in UI but is not consistently populated or semantically stable. |
| `title` | constructed from parties | 283/283 stored normalized today | Useful display helper, but not court-reported truth. |
| `court_type` | derived classification | 283/283 stored normalized today | Useful tag, but not a court-reported field unless sourced from enum/reference. |
| `order_count` / `hearing_count` | provider counts or computed from arrays | Mixed source/computed behavior | "0" can be a computed absence, not a provider fact. |

## The Next Date Trap

`nextHearingDate` must not be shown as "Next hearing" just because the raw field is populated.

Verified raw counts by status:

| Status | Snapshots | Raw `nextHearingDate` Present | `nextHearingDate == decisionDate` | Next Date Before 2026-05-28 |
| --- | ---: | ---: | ---: | ---: |
| `PENDING` | 128 | 118 | 0 | 80 |
| `DISPOSED` | 118 | 88 | 65 | 87 |
| `DISMISSED` | 13 | 13 | 13 | 13 |
| `PART_HEARD` | 15 | 15 | 0 | 15 |
| `RESERVED` | 3 | 3 | 0 | 3 |
| `ALLOWED` | 3 | 3 | 0 | 3 |
| `PARTLY_ALLOWED` | 3 | 3 | 0 | 3 |

Design implication:

- For terminal statuses (`DISPOSED`, `DISMISSED`, `ALLOWED`, `PARTLY_ALLOWED`), reject `next_date` unless a future-listing exception is later proven by source evidence and explicitly modeled.
- If `nextHearingDate == decisionDate`, reject it as a next listing.
- For active statuses (`PENDING`, `PART_HEARD`, `RESERVED`), accept only when date semantics are safe:
  - parseable provider date;
  - not on or before a known terminal date;
  - not on or before latest completed hearing;
  - future or within the approved recent-listing grace window.
- If an active matter has a past `nextHearingDate` outside the approved gate, withhold it. Do not expose a `last_reported_listed_date` alternative in v1. The timeline is the history surface.

Unspoken truth: Problem 1's refresh-first import reduces stale provider cache risk, but it does not solve semantic ambiguity. Freshly scraped data can still contain a terminal date in a field named `nextHearingDate`.

## Tribunal Payload Pattern

The 42 tribunal snapshots are the strongest evidence that "read only `courtCaseData`" is not safe.

| Tribunal Field | `courtCaseData` Coverage | `tribunalCaseData` Coverage | Decision |
| --- | ---: | ---: | --- |
| `courtName` | Missing for tribunal cases in observed data | 42/42 tribunal snapshots | Mandatory targeted fallback. |
| `caseNumber` | Missing for tribunal cases in observed data | 42/42 tribunal snapshots | Mandatory targeted fallback. |
| `lastHearingDate` / `lastBusinessDate` | Inconsistent | Present in tribunal family | Use only with explicit source path. |
| NCLT-specific metadata | Not in generic block | Present in tribunal family | Evidence/AI or future tribunal-specific detail, not top-line UI by default. |

The right design is not "merge every sibling block by richness." The right UI-SOT design is targeted source precedence:

```text
court_name:
  courtCaseData.courtName
  -> tribunalCaseData.courtName
  -> descriptions.enumLookup.courtCode[cnrCourtCode]
  -> null

case_number:
  courtCaseData.caseNumber
  -> tribunalCaseData.caseNumber
  -> null
```

Every fallback must create a source-index entry. If enum lookup supplies the court name, the source path should point to `descriptions.enumLookup.courtCode.<code>` and record `courtCaseData.cnrCourtCode` as the key evidence.

## Hearing History Pattern

Hearing history is valuable, but it should feed a timeline first, not top-line facts.

Verified item-shape counts across duplicated snapshots:

| Family | Rows | Strong Fields |
| --- | ---: | --- |
| `historyOfCaseHearings` | 4,966 rows | `businessOnDate` 4,912, `hearingDate` 4,673, `purposeOfListing` 4,386, non-empty `judge` 4,032, `causeListType` 691 |
| `businessOnDateEntries` | 3,060 rows | `date` 3,060, `petitioner` 3,060, `respondent` 3,060, `business` 3,006, `nextPurpose` 3,050, `nextHearingDate` 3,021 |

Trust rules:

- `businessOnDate` is the completed hearing/event date in `historyOfCaseHearings`.
- `hearingDate` in hearing history should be treated as the next-listed date from that hearing, not the event date.
- `businessOnDateEntries.date` is the event date and `business` is proceeding text; this is good evidence but exists in only 54 snapshots and 10 unique CNRs.
- `purposeOfListing` and `nextPurpose` are useful timeline labels, not stable top-line matter stage.
- Do not derive `last_hearing_date` from history unless the UI contract explicitly marks it as derived. The safer Problem 2 posture is explicit field only, plus timeline visibility.

## Orders And Files Pattern

Orders are a strong evidence layer and a good secondary UI surface.

| Raw Family | Rows | Verified Strong Fields | Decision |
| --- | ---: | --- | --- |
| `courtCaseData.interimOrders` | 913 | `orderDate`, `description`, `orderUrl` all 913/913 | Normalize as orders when present. |
| `courtCaseData.judgmentOrders` | 759 | `orderDate` 759/759, `orderUrl` 759/759, `orderType` 756/759 | Normalize as orders when present. |
| `files.files` | 1,437 | `pdfFile`, `markdownFile`, `markdownContent` all 1,437/1,437 | Preserve for source/AI/order reading. |

Trust rules:

- Order date and URL metadata are consistent enough for an Orders tab/list.
- `files.files[].markdownContent` can feed AI summaries and source inspection, but long text should not be flattened into top-line UI fields.
- Provider/order `aiAnalysis` must be treated as AI/provenance evidence needing review. In this corpus, case-level `caseAiAnalysis` is null for all snapshots; file-level `aiAnalysis` is non-null in only 34 file rows.

## Applications, Notices, Filed Documents, Linked Matters

These are real legal-operational evidence families, but not top-line matter identity.

Verified corpus presence:

| Family | Snapshot Coverage | Unique CNR Coverage | UI Decision |
| --- | ---: | ---: | --- |
| `interlocutoryApplications` | 126/283 | 42/87 | Evidence/detail surface. Do not force into top-line UI. |
| `notices` | 23/283 | 9/87 | Evidence/detail surface. |
| `filedDocuments` | 53/283 | 18/87 | Evidence/detail surface. |
| `linkCases` | 41/283 | 13/87 | Evidence/detail surface. |

Other-agent analysis reports IA item fields such as `filedBy`, `status`, `regNo`, `filingDate`, `particular`, and `remark` with strong coverage inside IA rows. A recheck in this pass confirmed 2,229 IA rows, with `filedBy` and `status` present in all rows, `regNo` in 2,181, `filingDate` in 2,212, `particular` in 2,082, and `remark` in 1,618.

Trust rule: normalize these as source-backed evidence records. Do not let their absence create "missing data" warnings unless a later case-archetype rule proves applicability.

## Enum Lookup Pattern

`descriptions.enumLookup` is a high-confidence label source in this corpus:

| Label Family | Mongo Evidence |
| --- | ---: |
| `descriptions.enumLookup.courtCode[cnrCourtCode]` | 283/283 snapshots, 87/87 CNRs |
| `descriptions.enumLookup.caseType[caseType]` | 283/283 snapshots, 87/87 CNRs |
| `descriptions.enumLookup.caseStatus[caseStatus]` | 283/283 snapshots, 87/87 CNRs |

Provider docs also expose a live Enum Reference endpoint with keys including `caseStatus`, `caseType`, `courtCode`, `courtType`, `benchType`, `judicialSection`, and `causeListType`.

Design decision:

- Enum labels may be used in UI when they are source-indexed to `descriptions.enumLookup`.
- Enum labels should not be treated as user or AI-generated expansions.
- Enum fallback is particularly important for `court_name` when direct `courtName` is absent.

## Fields Provider Docs Mention But DB Does Not Prove For UI SOT Yet

| Field/Family | Provider Docs Evidence | Corpus Evidence | Decision |
| --- | --- | --- | --- |
| `actsAndSections` | Search example and docs mention it, with warning that exact filter coverage is limited | No reliable normalized `acts_sections` in current stored matter payloads; case-detail coverage not proven | Evidence/search/AI only until direct Case Detail coverage is measured. |
| `caseCategory` | Docs say actual case data category is free-form court text, not enum | Not established as stable UI SOT in current corpus | Evidence/detail only. |
| `causeListType` | Enum/reference and hearing rows mention it | 691/4,966 hearing-history rows | Timeline/evidence label only. |
| Caveats / pre-trial applications | Official app help has separate surfaces | Sparse/partial in current case-detail corpus | Evidence/detail only; no missing warning. |
| Provider AI analysis | Provider docs and file rows expose AI fields | `caseAiAnalysis` null in 283/283; file `aiAnalysis` non-null in 34 rows | AI evidence requiring review, never UI truth. |

## Current Business Service Normalizer Risks

These are not accusations; they are the exact places the Problem 2 design must tighten.

| Current Behavior | Evidence | Product Risk | Desired Direction |
| --- | --- | --- | --- |
| Broad alias extraction for core matter fields | `normalizer.py` maps many aliases for `next_date`, `case_type`, `stage`, `current_purpose`, `acts_sections`, parties, advocates, etc. | A populated UI field can look equally trusted whether it came from a solid canonical field or a speculative alias. | Split UI-SOT fields from evidence graph fields; every UI-SOT field has approved source paths. |
| Generic sibling case-data merge by "richness" | `_merged_case_data_blocks()` merges `courtCaseData`, `tribunalCaseData`, and any `*CaseData` block by value richness. | It can be useful for evidence, but too permissive for UI-SOT identity fields. | Targeted precedence for tribunal fields and source-indexed enum fallback. |
| `case_number` can fall back to `registrationNumber` | Current construction uses `["caseNumber", "caseNo", "registrationNumber"]`. | UI can display a registration number as if it were the court case number. | Keep `case_number` nullable; display `registration_number` separately. |
| `stage` and `current_purpose` use purpose/hearing fallbacks | Current code derives from `stage`, `stageOfCase`, `purpose`, and latest hearing purpose. | Lawyers may read it as the current court stage when it may be a last listing purpose. | Make stage a secondary/evidence label unless direct stable source exists. |
| Stored snapshots have 241 `next_date` values | Raw corpus has 243 raw next dates, including terminal and stale-looking dates. | Old normalized data over-trusts `nextHearingDate`. | New normalized `next_date` must be gated and often null. |
| `title`, `court_type`, and some counts are derived | Stored normalized has these populated broadly, but they are not direct court facts. | UI can blur display helpers with provider truth. | Mark as derived display helpers or remove from trusted matter facts. |
| Source index exists but not all derived values have source proof | Current source index is useful, but derived fields can lack a raw proof path. | Trust badges cannot be backend-owned if provenance is missing. | UI-SOT fields require source refs; derived helpers carry `derived_from` metadata or stay UI-only. |

## Proposed Normalized UI SOT Contract

`matter_ui_sot` is the only object Angular reads for top-line matter display. It is intentionally flat, nullable, and boring. Broad evidence and source detail stay outside this object.

```python
class MatterUiSot:
    cnr_number: str
    case_status: str
    case_status_label: str
    petitioners: list[str]
    respondents: list[str]
    case_type: str
    case_type_label: str | None
    court_name: str | None
    court_code: str
    filing_number: str
    registration_date: str
    next_date: str | None
    next_date_display_mode: str | None  # "upcoming" | "recent" | "withheld" | None

    # P1 detail fields. Nullable means invisible in UI, not "missing."
    case_number: str | None
    registration_number: str | None
    filing_date: str | None
    first_hearing_date: str | None
    last_hearing_date: str | None
    decision_date: str | None
    advocates: list[str]
    judges: list[str]
```

Field rules:

| Field | Raw Source Rule | UI Rule |
| --- | --- | --- |
| `cnr_number` | `courtCaseData.cnr` | Always present after validation. |
| `case_status` | `courtCaseData.caseStatus` | Always present as provider enum code. |
| `case_status_label` | `descriptions.enumLookup.caseStatus[caseStatus]` | Always present in current corpus; use source-indexed enum label. |
| `petitioners` | `courtCaseData.petitioners` | Always present; preserve provider spelling. |
| `respondents` | `courtCaseData.respondents` | Always present; preserve provider spelling. |
| `case_type` | `courtCaseData.caseType` | Always present as provider enum code. |
| `case_type_label` | `descriptions.enumLookup.caseType[caseType]` | Nullable if enum lookup is absent. |
| `court_name` | `courtCaseData.courtName` -> `tribunalCaseData.courtName` -> `descriptions.enumLookup.courtCode[cnrCourtCode]` | Nullable, but usually resolved. |
| `court_code` | `courtCaseData.cnrCourtCode` | Always present; fallback display identifier if `court_name` is null. |
| `filing_number` | `courtCaseData.filingNumber` | Always present in current corpus. |
| `registration_date` | `courtCaseData.registrationDate` | Always present in current corpus. |
| `next_date` | `courtCaseData.nextHearingDate` or latest hearing next date only after lifecycle gate | Nullable. If gate fails, set null. |
| `next_date_display_mode` | Business Service gate output | `"upcoming"` for future, `"recent"` only inside approved grace window, `"withheld"` only for internal/debug display contracts, otherwise null. Angular v1 does not render withheld dates. |

### P1 Detail Fields

These belong in the matter detail or expanded sections. They are still part of `matter_ui_sot`, but null values are invisible.

| Field/Family | Rule |
| --- | --- |
| `case_number` | Direct `courtCaseData.caseNumber` or `tribunalCaseData.caseNumber`; no registration fallback. |
| `registration_number` | Separate field. |
| `filing_date` | Direct field only. |
| `first_hearing_date` | Direct field only. |
| `last_hearing_date` | Explicit field only. Do not derive from history for UI SOT. |
| `decision_date` | Terminal/decided cases only; do not use as next date. |
| `advocates` | Display when present; preserve raw spelling. |
| `judges` | Display when present; absence is not always a warning. |

### Source-Backed Detail Families

These stay outside `matter_ui_sot` and are rendered by detail surfaces, timelines, orders, or source views.

| Family | Rule |
| --- | --- |
| `timeline_events` | Build from `businessOnDateEntries`, `historyOfCaseHearings`, and order dates with source refs. |
| `orders` | Build from interim orders, judgment orders, and files with source refs. |

### Tier 3: Evidence / AI / Ask AI

These should be normalized as evidence records or kept raw for AI, but not rendered as top-line truth.

| Family | Why |
| --- | --- |
| `stage`, `purpose`, `current_purpose` | Semantically fragmented and court-staff-entry dependent. |
| IAs, notices, filed documents, linked matters | High value, but secondary and not universal. |
| `business` proceeding text | Valuable for summaries/readiness, but too verbose and shorthand-heavy for top-line UI. |
| `acts_sections` | Provider docs warn limited coverage; current corpus does not prove Case Detail reliability. |
| `caseCategory`, `district`, `caseDurationDays`, `disposalType` | Useful context but conditional/free-form/derived. |
| Provider/file `aiAnalysis` | AI output requiring review. |
| NCLT-specific metadata | Useful in tribunal detail/AI, not generic top-line matter identity yet. |

## UI Display Rules

The Angular UI should remain thin:

- It should display `matter_ui_sot` for top-line matter fields.
- It should not inspect raw provider JSON.
- It should not infer freshness, source reliability, or field meaning from labels.
- It should not show empty placeholders as if data is missing from OmInsights; absence can be intentional trust protection.
- It should prefer neutral copy:
  - `Latest court record ready`
  - `Court record did not provide this`
  - `Review before saving`
- It should avoid assertive legal conclusions:
  - no `overdue`, `expired`, `defective`, `time-barred`, `urgent`, or `next step` unless backed by a separate reviewed rule.

Null rendering is part of the contract:

| `matter_ui_sot` Value | Angular Rendering Rule |
| --- | --- |
| `next_date is null` | Render nothing. No empty row and no "not available" text. |
| `court_name is null` | Show `court_code` as the court identifier. |
| `case_number is null` | Do not show a case-number row. |
| `last_hearing_date is null` | Do not show it. Timeline carries history. |
| `judges` is empty | Do not show a judges row. |
| Any nullable P1 field is null | Omit the row. Null means withheld or unavailable, not an error state. |

The rule: null fields are invisible, not "missing." The UI does not apologize for absent data.

## Quality Metadata Needed From Business Service

For v1, field-level quality/provenance metadata should live in the stored snapshot and source/detail inspection surface, not in the normal Angular top-line response.

The API response to Angular should return the flat `matter_ui_sot` object. If `matter_ui_sot.next_date` is null, Angular does not need to know whether the backend withheld it because it was terminal, stale-looking, unparseable, or unsupported.

Business Service should still persist field-level diagnostics for QA/debugging, for example:

- source refs used for each accepted UI-SOT field;
- raw paths considered for withheld fields;
- withhold reason such as `raw_next_date_terminal_or_stale`;
- parse and lifecycle-gate diagnostics.

Those diagnostics can be shown later in a source snapshot or QA view. They should not become Angular v1 decision logic.

## Decisions To Lock Before Implementation

| Decision | Recommendation |
| --- | --- |
| Past active `nextHearingDate` gate | Accept future or within approved recent grace only. If the gate fails, set `next_date = null`; do not expose `last_reported_listed_date` in v1. |
| Terminal status future listing exception | Withhold for now unless we find real court payloads where a terminal case is post-disposal listed and provider marks that explicitly. |
| `last_hearing_date` derivation from history | Explicit field only for `matter_ui_sot`; timeline already shows history. |
| `case_number` fallback | Remove registration-number fallback from `case_number`; keep separate `registration_number`. |
| Court-name enum fallback | Use it, but source-index it to `descriptions.enumLookup.courtCode[cnrCourtCode]`. |
| Stage/current purpose | Move out of top-line UI until direct stable source patterns are proven. |
| Orders count | Show actual normalized orders list/count when orders are parsed; avoid court-truth wording for computed zero. |

## Implementation Direction After Design Lock

The final implementation should split the normalizer output into two layers:

```text
normalized_payload
  matter_ui_sot            flat UI contract; only top-line/detail fields Angular reads
  timeline_events          source-backed events
  orders                   source-backed orders/files
  evidence                 broad source-backed legal evidence graph
  raw_payload              retained by snapshot policy
  source_index             proof map for normalized fields/evidence
  quality                  snapshot/debug diagnostics, not Angular v1 top-line logic
  provider_transport       freshness and request metadata
```

This avoids forcing one `matter` object to serve both as a lawyer-facing preview and as a broad AI evidence carrier.

The hidden cost of not splitting: we will keep arguing field-by-field whether a broad evidence alias is safe enough for the UI. That is the trust gap itself.
