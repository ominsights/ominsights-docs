# QA Work 18: Legal CNR Import E2E

Date: 2026-05-11

## Scope

This QA pass covered the Legal CNR import path after the pre-CE / Phase 2-3 hardening changes, with focus on the browser-reported failure:

`POST /v1/businesses/me/verticals/legal/matters/import-cnr/confirm -> 422 Unprocessable Entity`

It also re-tested the trust-sensitive eCourts order PDF flow for duplicate handling after delete/reimport of the same CNR.

## Findings And Fixes

| Area | Finding | Fix | Status |
| --- | --- | --- | --- |
| Import confirm API | The backend request model requires `client_role` when confirming an import without a custom matter payload, but the UI sent only `snapshot_id`. FastAPI rejected the request before legal service logic ran. | Added `client_role` to the UI import payload and exposed a client-side selector before saving an imported matter. | Fixed |
| Import UX | Error copy still implied only CNR format problems even when confirm validation failed. | Updated validation copy to ask the user to check import details. | Fixed |
| Order PDF duplicates | Provider payloads or retry paths could dispatch the same order more than once, and a local concurrent download could upload before the first upload became visible to the second worker. | Dedupe provider orders before dispatch and re-check project documents under a local upload lock immediately before upload. | Fixed |
| Background PDF status UX | After import, the detail page can briefly show a downloading state until File Processing completes. A manual reload shows the linked PDF once processing finishes. | Recorded as a UX improvement: add short polling/refresh on order PDF status when any imported order is still downloading. | Remaining P2 |

## Browser E2E Evidence

Test CNR: `APGU000054682016`

1. Opened `/my/business/vertical/legal/matters`.
2. Clicked `Import CNR`.
3. Entered `APGU000054682016`.
4. Preview returned the expected court data:
   - Title: `Muppalla Anjaneyulu vs Karasala Sivaiah and 9 others`
   - Court: District Court
   - Status: Disposed
   - Events: 56
   - Orders: 1
   - Order review candidates: 1
5. Confirm screen showed the new `Confirm your client side` selector.
6. Clicked `Save imported matter`.
7. Confirm no longer returned 422 and navigated to the created matter detail page.
8. Verified the order PDF was downloaded through the provider order-md path, uploaded into the matter project, processed by File Processing, and linked to the matter.

## Delete/Reimport Dedup Evidence

1. Deleted the imported matter from the real browser UI.
2. Re-imported `APGU000054682016` from the browser.
3. Verified the import succeeded without duplicate active matters.
4. Verified persistence state after File Processing completed:
   - Exactly one active matter for the CNR.
   - Matter linked to one project.
   - Project contains exactly one order PDF document.
   - Matter `linked_document_ids` contains exactly one document id.
   - The document metadata includes:
     - `source_provider=ecourts_india`
     - `source_cnr_number=APGU000054682016`
     - `source_order_key=ecourts_india:APGU000054682016:order-1.pdf`

## Verification Commands

Business Service:

```bash
cd /Users/yaswanthmuppala/Om_Projects/om-insights-business-service
python3 -m pytest tests/verticals/legal/test_import_service.py::test_order_pdf_dispatch_dedupes_duplicate_provider_orders \
  tests/verticals/legal/test_import_service.py::test_order_pdf_concurrent_local_upload_rechecks_project_docs_before_duplicate_upload \
  tests/verticals/legal/test_import_service.py::test_order_pdf_dispatch_claims_download_before_thread_start \
  tests/verticals/legal/test_import_service.py::test_order_pdf_dispatch_reuses_existing_project_document_when_present -q
python3 -m pytest tests/verticals/legal -q
python3 -m pytest tests/business_mode tests/verticals/legal tests/test_user_document_upload_route.py -q
python3 -m py_compile api/verticals/legal/*.py api/v1/business_mode/*.py
```

Results:

- Targeted order PDF tests: 4 passed
- Legal vertical suite: 69 passed
- Business Mode + Legal + document upload route: 201 passed
- Python compile: passed

Admin Portal:

```bash
cd /Users/yaswanthmuppala/Om_Projects/om-insights-admin-portal-ui/admin-portal
npm run build -- --configuration=production
```

Result: passed. Existing SCSS budget warnings remain for Legal detail, Business workspace, and Subscription styles.

## Final Verdict

The 422 import-confirm failure is fixed. The CNR import, confirm, provider order PDF download, File Processing ingestion, and delete/reimport dedupe path were verified through the browser with real local services. The remaining improvement is UX polling for background PDF status so users do not need to reload after File Processing completes.

