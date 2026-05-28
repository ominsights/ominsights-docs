# Legal eCourts Court Record Facts Implementation Plan

Date: 2026-05-28

Status: implementation contract for Problem 2.

## Product Truth

The UI must not present ambiguous provider JSON as trusted court truth. eCourts Case Detail is inconsistent across district courts, high courts, tribunals, and NCLT-style payloads. The normalized layer must therefore be small, explicit, and confidence-gated.

Unspoken truth: a populated field is not automatically useful. For lawyers, a wrong "next hearing" or made-up stage is worse than an absent field. The product should behave like an information provider, not a judge.

## Source Layers

Tier 1 is `court_record_facts`. It is the only top-line provider-owned fact contract used by import preview, matter persistence, matter list/detail display, and sync updates.

Tier 2 is raw retained provider payload plus evidence families. It remains available for AI summaries, enrichment, source snapshot inspection, and QA. It is not the UI source of truth.

`normalized_payload` is lean. It contains only the imported/synced facts and workflow rows, not provider transport, quality metadata, raw source index, or broad extracted objects.

## Field Contract

`LegalCourtRecordFacts`:

| Field | Type | Rule |
| --- | --- | --- |
| `cnr_number` | `str` | Provider CNR only. |
| `case_status` | `str` | Provider case status code/text. |
| `case_status_label` | `str | null` | `descriptions.enumLookup.caseStatus` when available. |
| `petitioners` | `list[str]` | Provider petitioner array only. |
| `respondents` | `list[str]` | Provider respondent array only. |
| `case_type` | `str` | Provider case type code/text. |
| `case_type_label` | `str | null` | `descriptions.enumLookup.caseType` when available. |
| `court_name` | `str | null` | Direct court name, targeted tribunal fallback, then `enumLookup.courtCode`. Code-like direct values yield to enum labels. |
| `court_code` | `str` | `courtCode` / `cnrCourtCode`. |
| `filing_number` | `str` | Explicit provider filing number only. |
| `registration_date` | `str` | Explicit provider registration date only. |
| `registration_number` | `str | null` | Explicit provider registration number only. |
| `case_number` | `str | null` | Explicit court or tribunal case number only. No registration fallback. |
| `filing_date` | `str | null` | Explicit provider filing date only. |
| `first_hearing_date` | `str | null` | Explicit provider first hearing date only. |
| `last_hearing_date` | `str | null` | Explicit provider last hearing date only. No history derivation. |
| `decision_date` | `str | null` | Explicit terminal date only. |
| `next_date` | `str | null` | Only active listing statuses, future date, not terminal, not before latest completed hearing. Otherwise null. |
| `advocates` | `list[str]` | Petitioner advocate array only. |
| `judges` | `list[str]` | Explicit judge array only. |
| `title` | `str | null` | Display helper from parties/CNR. Not a provider legal fact. |

Fields not in this table do not belong in the UI source of truth.

Workflow metadata may travel beside the facts object for import/snapshot operations:

| Field | Type | Meaning |
| --- | --- | --- |
| `source_warnings` | `list[LegalProviderWarning]` | Backend-owned warnings for preview/QA display. Not a court-reported fact. |
| `raw_snapshot_id` | `str | null` | Link back to the retained raw snapshot. Not a court-reported fact. |
| `trust_state` | `LegalProviderTrustState` | Matter-level workflow state for the normalized provider result. Not per-field provenance and not a UI assertion about legal correctness. |

## API Contracts

Ready import preview:

```text
LegalMatterImportPreviewResponse:
  status: "ready"
  snapshot_id: str
  snapshot_expires_at: str
  provider: str
  checked_at: str
  court_record_facts: LegalCourtRecordFacts
  timeline_events: list[LegalTimelineEventDraft]
  orders: list[LegalCourtOrderDraft]
  obligation_candidates: list[LegalObligationCandidateDraft]
  change_signals: list[LegalChangeSignalDraft]
  warnings: list[LegalProviderWarning]
```

Refresh/candidate import response:

```text
LegalMatterImportRefreshResponse:
  status: "refreshing" | "refresh_timeout" | "not_found_after_refresh" | "provider_unavailable"
  cnr_number: str
  provider: str
  message: str
  checked_at: str
  retry_after_seconds: int
  max_wait_seconds: int
  refresh_snapshot_id: str | null
  candidate: LegalMatterImportCandidate | null
  warnings: list[LegalProviderWarning]
```

Clean break: `preview.matter` is removed from the API. Angular reads `court_record_facts`. No compatibility alias.

## Import And Persistence

`POST /matters/import-cnr/preview` starts refresh-first import. Search candidate data remains display-only and cannot be confirmed. A saveable preview exists only when refreshed Case Detail normalizes into `court_record_facts`.

Confirm accepts only snapshots where:

- `request_kind == "import_cnr_preview"`
- top-level `provider_transport.import_freshness == "refreshed_case_detail"`
- `normalized_payload.court_record_facts` exists

The persisted matter record is populated from `court_record_facts` only. Stage, purpose, counts, district/state, acts/sections, respondent advocates, and last business text are not imported from weak provider aliases.

Matter schema note: `case_type_full` is the legacy matter-field name for `court_record_facts.case_type_label`. They are the same semantic value and should not be treated as two different provider facts.

`court_type` is currently set to `other` on import and not updated by sync because the current provider corpus does not prove a reliable court hierarchy/source rule. Do not make it meaningful until a source-backed derivation rule exists.

Existing test data does not require migration. In pre-prod, stale test matters can be re-imported or naturally refreshed.

## Sync Contract

Court sync refresh also consumes `court_record_facts`.

`_provider_state_update()` updates only trusted provider-owned matter fields:

- status from `case_status`
- next date from gated `next_date`
- court identity and case identifiers
- filing/registration/decision/first/last hearing dates where explicit
- parties, petitioner advocates, and judges when provider facts are present and lawyer-owned edits are protected

Fields demoted from the UI source of truth are not synced as matter facts:

- `court_stage`
- `current_purpose`
- `last_business_text`
- provider-derived counts
- district/state
- acts/sections

Change signals remain for true changes and workflow evidence. They should not resurrect weak fields into matter state.

## UI Rendering

Angular stays thin. It never calls provider APIs, never infers freshness from labels, and never reads raw provider data for top-line display.

Null rendering rules:

| Null field | UI behavior |
| --- | --- |
| `next_date` | Hide the next-date row. No "not available" apology. |
| `court_name` | Show `court_code` as the identifier. |
| `case_number` | Hide case-number row. |
| `last_hearing_date` | Hide the row. Timeline remains the history surface. |
| `judges` empty | Hide judges row. |

Import preview copy:

- Loading: "Checking latest court record"
- Candidate: "Court match found"
- Ready: "Latest court record ready"
- Save is disabled until `status === "ready"`
- No amber "Needs review" badge on ready preview; use neutral "Review before saving"

## UI Assertiveness Audit

Now:

- Import preview no longer displays stale/cached readiness.
- Ready preview no longer has "Needs review" badge.
- Import preview hides null facts instead of showing "not available" rows.

Problem 8 / separate UI trust pass:

- Matter list date tones: overdue/today/upcoming are only safe after the `next_date` gate, and still need calmer copy.
- Dashboard "Today's hearings" and "Overdue obligations" need review because urgency may be based on provider dates or AI-created obligations.
- Matter detail severity chips and lifecycle labels need a source-backed audit. Keep user-created obligations; soften provider-inferred urgency.

Keep:

- User-authored obligations, hearing notes, linked documents, and review states. These are lawyer/workspace-owned facts, not provider inference.

## Folder Split

The eCourts normalizer was becoming a god file. The split is:

- `payload_view.py`: raw Case Detail shape and targeted block access.
- `date_policy.py`: next-date and explicit last-hearing gating.
- `court_record_facts.py`: trusted UI/persistence fact contract.
- `normalized_payload.py`: lean snapshot payload construction.
- `source_index.py`: provenance for court facts, timeline, orders, and evidence.
- Existing mixins keep evidence and order normalization separate.

Future split by service can follow these boundaries: provider transport, raw payload retention, fact normalization, evidence extraction, and workflow sync.

`cnr-import-panel` extraction is deferred intentionally. The trust fix was completed in-place and the list page shrank enough that the extraction is no longer required for this problem. If the list page grows again or import state starts crowding list concerns, extract a focused panel that owns CNR input, candidate state, ready preview, client-side selection, and save.

## Dead Code

Remove or do not reintroduce:

- broad block richness merging as source-of-truth selection
- stage/purpose derivation from `stageOfCase`, `purpose`, or hearing history for UI/matter facts
- fallback next-date derivation from hearing history when top-level provider listing is stale
- last-hearing derivation from hearing history or tribunal `lastBusinessDate`
- `provider_transport`, `quality`, and `source_index` inside `normalized_payload`
- import API `matter` alias
- cached Case Detail import preview paths

Legacy tests that asserted the old broad `matter` draft was importable or that weak aliases became UI facts were deleted/replaced with `court_record_facts` tests. Do not reintroduce skipped compatibility tests for the old contract.

Clarification: hearing history may be used as negative evidence to reject an unsafe `next_date`. It must not be used to derive/display `last_hearing_date` or to fabricate a replacement next listing.

## Open Truths

The Mongo corpus is 283 snapshots, not millions. The design handles unknown shapes by failing closed: unknown fields remain raw/evidence only until repeated corpus analysis proves they are safe for `court_record_facts`.

When new court payload shapes appear, the rule is:

1. retain raw payload,
2. observe patterns across a corpus,
3. add a narrow fact only with source-index and tests,
4. keep Angular unchanged unless the fact joins `court_record_facts`.
