# QA Work 19: Legal Timeline Working Memory

Date: 2026-05-11
Owner: Codex
Scope: Legal matter timeline, eCourts provider normalization, order/PDF date mapping, event notes, linked files, and readiness cues.

## Goal

Make the Legal timeline behave like a lawyer's working memory and pre-hearing readiness map, not a passive hearing-history list.

## Provider Raw JSON Review

External reference checked: eCourtsIndia API documentation describes order PDF/markdown retrieval through `GET /api/partner/case/{cnr}/order-md/{filename}`, where `filename` is the bare order filename from case-detail order metadata. This is why the implementation treats order filename/date as the trusted mapping input instead of opening provider display/blob URLs directly.

Additional eCourts docs checked:

- Case detail responses include `historyOfCaseHearings`, `businessOnDateEntries`, and `interimOrders` / `judgmentOrders` with `orderDate` and bare `orderUrl` filenames.
- Error docs list `INVALID_FILENAME` with guidance to use the bare filename from `orderUrl`.
- Important notes say order markdown conversion can take up to 300 seconds and full order text may already be available in case detail under `files[].markdownContent`; therefore default import should use retained case detail text and avoid unnecessary conversion calls.
- Best practices recommend caching responses and using refresh sparingly; when provider credits were exhausted, retained raw snapshots became the audit source for normalization proof.

Validated live provider normalization against multiple eCourts CNRs and payload shapes:

| CNR | Shape Observed | Timeline | Orders | Result |
| --- | --- | ---: | ---: | --- |
| APHC010571632023 | High Court compact history + many orders | 16 | 9 | Order dates matched timeline dates; no unmatched order dates in first audit |
| APHC010000022023 | High Court duplicate same-date compact rows | 4 | 1 | Order now attaches only to the richer outcome row for that date |
| APHC010654082016 | Disposed High Court + final orders | 4 | 3 | Disposal row marked critical; orders mapped to event dates |
| TSHC040005022025 | Telangana sparse district/high-court style | 1 | 0 | No fake order links created |
| TSHC010000012023 | Long Telangana timeline, no orders | 23 | 0 | Ordinary hearing rows no longer all warn as important |
| APGU000054682016 | District rich `businessOnDateEntries` + order markdown/file data | 56 | 1 | Party death, for-steps, compliance, disposal cues marked generically |

Provider temporarily returned `LEGAL_PROVIDER_BAD_RESPONSE` during a later repeated audit run, so the final browser import path could not be re-run against live provider at that moment. The earlier live audit and focused normalization tests cover the raw-shape contract.

Provider credits were later exhausted, so the final normalization verification used retained raw payloads from MongoDB (`vertical_legal_court_imports`) instead of additional provider calls.

## Stored Snapshot Backfill

Added and ran:

```bash
cd /Users/yaswanthmuppala/Om_Projects/om-insights-business-service
.venv/bin/python scripts/backfill_legal_import_normalization.py --sync-matter-rows --apply
```

Result:

- Scanned 10 retained eCourts snapshots.
- Updated 6 retained APGU import snapshots from stale normalized JSON.
- Confirmed immediate second dry-run was zero-diff.
- Backfilled the confirmed APGU matter's 56 provider-derived timeline rows without touching user-authored notes/document links.
- Confirmed the APGU order is now mapped to the exact `2023-05-04` disposal event with `source_order_ids=["order-1.pdf"]`, `importance=critical`, and context reasons `case_disposal_or_dismissal`, `compliance_or_direction`, `order_available`.
- Confirmed snapshot normalized payloads now show importance distribution: 48 important, 5 critical, 3 normal.

## Bugs / Gaps Fixed

| Area | Fix |
| --- | --- |
| Order-to-timeline mapping | Normalization now attaches order IDs to exact matching event dates using stable order metadata, not provider display/blob URLs. |
| Duplicate same-date rows | Same-date order attachment prefers the row with richer business text / next hearing movement, preventing the same order from appearing on duplicate same-date placeholders. |
| Noisy timeline warnings | Generic `timeline_intelligence.py` classifies context reasons and avoids warning on every ordinary `HEARING`. |
| Event memory | Timeline events now support `hearing_note`, `note_directions`, `note_document_ids`, `linked_document_ids`, `source_order_ids`, `importance`, and `context_reasons`. |
| Event notes | Post-hearing capture updates an existing provider event when `event_id` is supplied; it only creates a standalone manual event when there is no provider event. |
| Multi-file links | Timeline event document linking appends document IDs idempotently instead of overwriting the old single linked document. |
| UI timeline | Timeline renders latest-first and keeps court fact, linked file chips, note, directions, warning cue, and link/edit actions on the same row. |

## Browser QA

Browser-tested on the local admin portal with the in-app browser:

| Scenario | Result |
| --- | --- |
| Open `/my/business/vertical/legal/matters` | PASS |
| Attempt CNR preview for APGU000054682016 | Provider returned safe error message; no crash |
| Create a manual Legal matter | PASS; navigated to detail page |
| Open Timeline tab | PASS; empty timeline state rendered |
| Log hearing note | PASS; created user-authored timeline event and two reviewable directions |
| Verify latest-first timeline label | PASS; displayed `1 events · latest first` |
| Link a document to the timeline event | PASS; linked file chip appeared on the event row |
| Re-open manual matter after backfill changes | PASS; timeline tab rendered `1 events · latest first`, lawyer note, directions, and linked file chip |
| Console errors | PASS; no app errors observed, only Vite/Angular dev logs |

## Continuation Audit: 2026-05-12

Fresh provider-backed preview imports were re-run after provider credits were restored. The audit cleared only one unconfirmed demo preview snapshot and stored 10 new preview snapshots for `ominsights_legal_dem_hyd_001`.

Evidence file:

- `/Users/yaswanthmuppala/Om_Projects/ominsights-docs/platform/qa/ecourts_mongo_preview_audit_2026_05_11.json`

Fresh CNR preview results:

| CNR | Timeline | Orders | Synthetic order rows | Missing mapped order IDs | Result |
| --- | ---: | ---: | ---: | ---: | --- |
| APGU000054682016 | 56 | 1 | 0 | 0 | PASS |
| APHC010214872023 | 9 | 2 | 0 | 0 | PASS |
| DLHC010239672023 | 1 | 1 | 1 | 0 | PASS |
| DLHC010213652023 | 6 | 6 | 6 | 0 | PASS |
| DLCT020446222022 | 11 | 10 | 0 | 0 | PASS |
| DLSW020513982019 | 34 | 23 | 1 | 0 | PASS |
| DLWT020121002021 | 16 | 14 | 0 | 0 | PASS |
| CGHC010173442014 | 4 | 2 | 0 | 0 | PASS |
| UKHA020175432024 | 1 | 1 | 0 | 0 | PASS |
| UPBU020037562025 | 2 | 0 | 0 | 0 | PASS |

Additional browser QA:

| Scenario | Result |
| --- | --- |
| Browser CNR preview for `UPBU020037562025` | PASS; preview rendered with 2 timeline events, 0 orders, no 422 |
| Browser confirm import for `UPBU020037562025` | PASS; imported matter detail opened, no 422 |
| Imported matter timeline ordering | PASS; latest event displayed first with `2 events · latest first` |
| Add note from imported timeline row | PASS; editor opened inline on the clicked row, not at page top |
| Escape while inline editor focused | PASS; editor closed without data mutation |
| Imported matter project docs | PASS after fix; General-project documents no longer appear as matter project documents |

## Verification Commands

```bash
cd /Users/yaswanthmuppala/Om_Projects/om-insights-business-service
.venv/bin/python -m pytest tests/verticals/legal/test_provider_normalization.py tests/verticals/legal/test_import_service.py -q
.venv/bin/python -m py_compile api/verticals/legal/*.py api/verticals/legal/adapters/*.py scripts/backfill_legal_import_normalization.py
.venv/bin/python scripts/backfill_legal_import_normalization.py --sync-matter-rows
.venv/bin/python -m pytest tests/business_mode tests/verticals/legal -q

cd /Users/yaswanthmuppala/Om_Projects/om-insights-admin-portal-ui/admin-portal
npm run build -- --configuration=production
```

Results:

- Focused backend tests: 52 passed after cached-normalization/backfill changes
- Fresh focused backend tests: 54 passed after order-only timeline rows
- Full Business Mode + Legal suite: 201 passed
- Python compile: PASS
- Snapshot backfill dry-run after apply: zero-diff
- Angular production build: PASS, with pre-existing component style-budget warnings

## Remaining Risks

- Provider-side reliability and credit monitoring still need beta alerting. The 2026-05-12 provider-backed preview audit passed, but provider availability remains an external dependency.
- Browser viewport resizing was not fully re-run in this pass; the production build passed and the event workspace uses responsive stacks, but a separate responsive matrix is still valuable before launch.
- This pass did not add a full provider fixture corpus. The live raw-shape audit should be converted into sanitized fixtures once stable sample payload export is available.

## Signoff

The Legal timeline is ready to serve as a source-linked working memory and readiness map for Phase 3 CE using both retained raw payload evidence and fresh provider-backed Mongo preview snapshots. The Business Service owns the normalized timeline intelligence and exact order/date/document mappings. The UI renders the persisted event state instead of inventing criticality locally. Event notes now stay inline with the clicked timeline row, and matter detail document surfaces are scoped to the matter project. No CNR-specific logic was added.
