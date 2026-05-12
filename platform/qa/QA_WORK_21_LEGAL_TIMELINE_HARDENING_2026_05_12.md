# QA Work 21: Legal Timeline Working-Memory Hardening

Date: 2026-05-12

## Scope

Hardened the Legal matter timeline so hearing notes, linked files, readiness packets, and CE-prep context behave like a lawyer-facing working memory rather than append-only audit noise.

## Bugs Fixed

| Severity | Issue | Fix |
|---|---|---|
| P0 | Saving a note on an existing timeline row duplicated the row in the UI. | Store now upserts the returned `timeline_event` by `event_id` instead of appending. |
| P0 | Re-saving note directions duplicated obligations. | Backend now replaces/upserts quick-capture directions by `source_event_id` + normalized direction text. |
| P0 | Editing an old hearing note could regress the matter `next_date`. | Backend now updates `next_date` only when there is no current date, the annotated hearing is the current date, or the new date does not move backwards. |
| P1 | Hearing note file links could only be added, not removed. | Added timeline document unlink repository/service/API route and UI remove button on file chips. |
| P1 | Note document links appended forever. | Annotating a timeline event now replaces the exact `note_document_ids` set while preserving non-note links. |
| P1 | Warning badge still showed after a lawyer note was captured. | Timeline context label returns empty once `hearing_note` exists. |
| P1 | `order_available` alone made too many events look alarming. | Provider context now preserves `order_available` as a reason but does not elevate ordinary order rows; judgment/disposal markers still elevate. |
| P1 | Readiness packet missed notes added to provider-imported rows. | Readiness now includes any timeline event with `hearing_note`, not just standalone manual events. |
| P1 | Readiness UI hid the actual lawyer note behind generic metadata. | Readiness item display priority now surfaces `hearing_note`, `note_directions`, and note document IDs. |
| P1 | CE extraction prompt lacked timeline working-memory context. | CE-prep context now includes notes, directions, event importance, context reasons, linked docs, source orders, and obligation source links. |
| P2 | Inline note editor showed noisy toast and bulky repeated header. | Removed the toast, compacted inline header, and added dirty-close protection. |
| P2 | Matter list date filters could blank the page with no empty state. | Empty-state now uses the filtered matter list and mentions date filters. |
| P2 | Daily workflow needed a quick cause-list style entry point. | Added `Today` and `This week` matter list filters. |

## Browser QA Evidence

| Scenario | Result |
|---|---|
| Edit existing provider hearing note twice | Passed. Event count stayed stable; old note text disappeared; no duplicate row. |
| Warning after note capture | Passed. Note row no longer shows `Useful for readiness`; other unannotated critical rows still do. |
| Readiness packet after note capture | Passed. `Post-hearing notes` section renders the actual lawyer note text. |
| Timeline document unlink on matter with file | Passed. Remove button removed the event file chip; reload/relink restored it correctly. |
| Duplicate CNR import preview for existing matter | Passed. UI shows existing-matter warning and disables `Save imported matter`. |
| Date filter with no today matters | Passed. Page shows `No matching matters` with clear filter action instead of blank list. |

## Verification Commands

```bash
cd /Users/yaswanthmuppala/Om_Projects/om-insights-business-service
python3 -m py_compile api/verticals/legal/*.py api/v1/business_mode/*.py
python3 -m pytest tests/business_mode tests/verticals/legal -q
```

Result: `203 passed`.

```bash
cd /Users/yaswanthmuppala/Om_Projects/om-insights-admin-portal-ui/admin-portal
npm run build -- --configuration=production
```

Result: passed. Existing SCSS budget warnings remain for workspace subscription/detail styles.

## Remaining Future-Only Gaps

| Gap | Status |
|---|---|
| Client WhatsApp/email hearing update from notes | Future product feature, not required for CE gate. |
| Court holiday awareness | Future calendar integration. Readiness still does not account for working-day calendars. |
| Full role-aware obligation assignment | Future workflow depth; current obligation capture stores source event/doc linkage. |
| Note edit history/audit trail | Future audit depth. Current behavior preserves latest lawyer note and prevents duplicates. |

## Final Verdict

The timeline now behaves as a stable working-memory surface: lawyer notes update in place, directions do not multiply, linked files are reversible, readiness sees provider-row notes, and CE receives source-linked timeline context. This is ready for the next CE layer from the Legal timeline side.
