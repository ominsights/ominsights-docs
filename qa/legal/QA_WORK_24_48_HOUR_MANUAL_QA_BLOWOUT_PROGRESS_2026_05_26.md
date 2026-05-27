# OmInsights 48-Hour Manual QA Blowout Progress

Status: local beta/demo path signoff, with explicit production smoke required.

This note records the lawyer-demo confidence sweep and the current local
real-service verdict. It is not a substitute for a post-deploy production smoke.

## Current Operating Rule

The one-CNR automated confidence suite is intentionally ignored for this sweep.
Browser-led, multi-CNR, real-service testing is the proof path. Service tests and
production builds still run after code changes because they protect the real app.

## Verification Run

| Surface | Command / check | Result |
|---|---|---|
| UI production build | `node node_modules/@angular/cli/bin/ng.js build --configuration=production` | Passed with existing budget/cache warnings |
| Business Service billing + legal tests | `python3 -m pytest tests/billing_entitlements tests/verticals/legal -q` | 475 passed |
| MCP legal tool contract | `pytest tests/models/test_legal_order_tool_contract.py -q` | 11 passed |
| BS focused source-ledger tests | `python3 -m pytest tests/verticals/legal/test_import_service.py::test_link_timeline_document_updates_event_and_matter_document_role tests/verticals/legal/test_import_service.py::test_noop_matter_source_updates_do_not_touch_ledger_timestamps tests/verticals/legal/test_matter_ai_summary_workflow.py::test_get_matter_ignores_document_updated_at_only_delta -q` | 3 passed |
| Business Service legal suite after CP6 fixes | `python3 -m pytest tests/verticals/legal -q` | 326 passed |
| BS focused court-refresh classifier tests | `python3 -m pytest tests/verticals/legal/test_court_signal_summary.py tests/verticals/legal/test_matter_ai_summary_workflow.py::test_court_refresh_summary_reuses_signal_ledger_metadata_for_manifest tests/verticals/legal/test_provider_normalization.py::test_ecourts_truncates_long_court_business_without_breaking_sync -q` | 5 passed |
| BS record-scoped session listing tests | `python3 -m pytest tests/unit/api/owner_workspace/test_chat_session_routes.py tests/unit/repositories/test_chat_session_repository.py tests/unit/services/test_chat_session_service.py -q` | 42 passed |
| CE Ask AI context/evidence/persistence tests | `.venv/bin/python -m pytest context_engine/tests/test_post_llm_persistence.py::test_redis_meta_mapping_serializes_scope_ledger_for_hash_storage context_engine/tests/test_evidence_planning.py context_engine/tests/test_context_needs_loading.py context_engine/tests/test_mcp_server_adapter_active_tools.py::test_prepare_tool_calls_empty_record_never_falls_back_to_broad_search -q` | 73 passed |
| BS focused Razorpay/payment tests | `python3 -m pytest tests/billing_entitlements/test_razorpay_adapter.py tests/billing_entitlements/test_payment_service.py tests/billing_entitlements/test_routes.py -q` | 28 passed |
| BS provider normalization tests after CP4 corpus gaps | `python3 -m pytest tests/verticals/legal/test_provider_normalization.py -q` | 102 passed |
| BS provider/repository tests after sync self-heal fix | `python3 -m pytest tests/verticals/legal/test_provider_normalization.py tests/verticals/legal/test_repository_contract.py -q` | 112 passed |
| BS provider normalization tests after party-sync protection | `python3 -m pytest tests/verticals/legal/test_provider_normalization.py -q` | 107 passed |
| Business Service legal suite after party-sync protection | `python3 -m pytest tests/verticals/legal -q` | 347 passed |
| BS CP8 KB/profile/billing focused tests | `python3 -m pytest tests/unit/services/test_business_profile_service.py tests/unit/api/owner_workspace/test_ask_ai_record_scope.py tests/billing_entitlements -q` | 176 passed |
| CE CP8 record-scoped KB tests | `.venv/bin/python -m pytest context_engine/tests/test_context_needs_loading.py context_engine/tests/test_pipeline_composition.py -q` | 67 passed |
| UI production build after Ask AI composer patch | `node_modules/.bin/ng build --configuration=production` with bundled Node path | Passed with existing budget warnings |
| UI production build after document issue helper cleanup | `node_modules/.bin/ng build --configuration=production` with bundled Node path | Passed with existing budget warnings |
| UI production build after owner-route recovery fix | `node_modules/.bin/ng build --configuration=production` with bundled Node path | Passed with existing budget warnings |
| BS document handoff tests after FP outage fix | `python3 -m pytest tests/test_document_processing_trigger.py tests/test_user_document_upload_route.py tests/test_document_service.py -q` | 30 passed |
| BS billing + legal suite after FP outage fix | `python3 -m pytest tests/billing_entitlements tests/verticals/legal -q` | 492 passed |
| BS billing + legal suite after temporal guard/display fix | `python3 -m pytest tests/billing_entitlements tests/verticals/legal -q` | 495 passed |
| UI production build after CP12 readiness freshness fix | `node_modules/.bin/ng build --configuration=production` with bundled Node path | Passed with existing budget warnings |
| UI production build after CP4 matter-load retry copy fix | `node_modules/.bin/ng build --configuration=production` with bundled Node path | Passed with existing budget warnings |
| UI production build after CP9 dashboard notification cleanup | `node_modules/.bin/ng build --configuration=production` with bundled Node path | Passed with existing budget warnings |
| CP14 Business Service billing + legal final focused suite | `python3 -m pytest tests/billing_entitlements tests/verticals/legal -q` | 497 passed |
| CP14 Context Engine touched final suite | `.venv/bin/python -m pytest context_engine/tests/test_context_needs_loading.py context_engine/tests/test_pipeline_composition.py context_engine/tests/test_evidence_planning.py context_engine/tests/test_post_llm_persistence.py -q` | 103 passed |
| UI production build after CP10 mobile fixes | `node_modules/.bin/ng build --configuration=production` with bundled Node path | Passed with existing budget warnings |
| CP3 Razorpay-origin webhook proof | Real Razorpay Checkout in Chrome/Playwright, ngrok webhook, BS API, Mongo proof | Passed: `payment.captured` webhook processed |

The stale documented command `tests/business_mode` does not exist in this
checkout. The current equivalent used for this pass is `tests/billing_entitlements`.

## CP1/CP2 Auth And Legal Business Setup

Evidence folder:

`ominsights-docs/qa/legal/evidence/48h-blowout-2026-05-26/cp1-cp2-auth-business/`

Real Chrome coverage completed:

- Registration empty-submit validation showed required-field errors.
- Invalid email, invalid phone, and weak-password validation showed clear
  client-side guidance.
- Duplicate email registration against the demo account returned a clean
  user-facing "already exists" path. The browser console contains the expected
  409 resource line from this deliberate negative branch.
- Fresh account registration succeeded and redirected into the authenticated
  owner workspace.
- Legal business registration empty-step validation showed required practice,
  domain, specialization, city, and area errors.
- Legal domain and litigation specialization were selected from the backend
  domain catalog.
- Legal business registration succeeded and returned updated business-scoped
  tokens; the user landed on `/my/dashboard`.
- A second tab opened the authenticated dashboard before deletion.
- The temporary account was deleted through the real Settings danger-zone
  confirmation and `DELETE /auth/me`, then both tabs returned to login or
  login-equivalent state.

Live proof:

- `cp1-cp2-auth-business-proof.json`
- Screenshots `01-register-empty-validation.png` through
  `08-temp-account-deleted-login.png`.

Evidence hygiene:

- CP1/CP2 evidence folder has no JWT-like token, bearer token, `access_token`,
  `refresh_token`, or plaintext test password string.

## CP3 Razorpay Payment Gate

Evidence folder:

`ominsights-docs/qa/legal/evidence/48h-blowout-2026-05-26/cp3-razorpay/`

Current proven state:

- Real product UI created a Razorpay test order through the authenticated BS
  checkout path: `order_SuEF932sLyifQa`.
- Real Chrome completed Razorpay test checkout with domestic test card
  `4718609108204366`, OTP `1234`, and Razorpay returned captured payment
  `pay_SuEQPuXe4H028f`.
- BS checkout confirmation returned HTTP 200 and activated the demo business on
  Chambers annual plan through paid test subscription truth, not manual DB edits.
- Subscription proof: plan `chambers`, status `active`, renews at
  `2027-05-27T02:57:53+00:00`.
- Payment proof: `payrec_7e859024896f46e1a476b4bff8efc0c1`, status
  `captured`, provider payment `pay_SuEQPuXe4H028f`, amount INR 24,999,
  `is_test=true`.
- Invoice proof: `inv_0e6ffdc90cbd4998a6f1616248ad3d8a`, status `issued`,
  linked to the captured payment.
- Bad webhook signature to `/v1/webhooks/razorpay` returned HTTP 400 with
  `INVALID_WEBHOOK` and created no payment/invoice/subscription side effects.
- Provider-side negative branch was real: the commonly shared card
  `4111111111111111` failed because Razorpay rejected international cards in
  this account context. The product path then passed with a domestic test card.
- Razorpay test webhook was created through Razorpay's real API:
  `SuJWGgwHaitlmK`, target
  `https://unaudited-chevron-reexamine.ngrok-free.dev/v1/webhooks/razorpay`,
  active for `payment.captured` and `payment.failed`.
- Local BS was restarted with the matching webhook secret, and a signed
  Razorpay-shaped webhook was posted through the public ngrok URL, not directly
  to localhost.
- Signed webhook proof:
  `rzp_signed_webhook_1779870497217-signed-webhook-ngrok-proof.json`.
  Result: first POST processed with HTTP 200, subscription activated to
  `starter`, payment record captured, invoice issued, duplicate replay returned
  `status=duplicate`, bad signature returned HTTP 400.
- Razorpay-origin webhook proof is now complete. A fresh temp QA business
  created real BS checkout `checkout_41ec87a101204351bc67c8d682a48e6b` for
  order `order_SuKdXd13xZKPUd`. A real Razorpay Checkout completed in Chrome
  and returned payment `pay_SuKfTG3U3IWJm7`. The test checkout page intentionally
  did not call the OmInsights checkout confirmation API, so activation had to
  come through webhook truth. ngrok recorded Razorpay POST
  `/v1/webhooks/razorpay` with HTTP 200, Mongo recorded provider event
  `SuKfxx3fWEDqGz` as processed, and BS subscription/payment/invoice APIs show
  Professional annual active with payment metadata
  `confirmation_source=webhook`.
- Razorpay-origin evidence files:
  `rzp_origin_1779872538_5829dd-setup-proof.json`,
  `rzp_origin_1779872538_5829dd-ngrok-request-proof.json`,
  `rzp_origin_1779872538_5829dd-webhook-origin-proof.json`, and
  `rzp_origin_1779872538_5829dd-api-subscription-proof.json`.

## Bugs Found And Fixed In This Slice

### 1. Stale import test fixture after fetch-first import

Location: Business Service legal import tests.

Actual: `test_confirm_rejects_refresh_request_snapshot_without_case_detail`
expected a refresh-pending snapshot, but its fake provider returned cached case
detail before the refresh branch was reached.

Fix: changed the test provider to the missing-then-pending fake so it proves the
real contract: refresh-request snapshots without case detail cannot be
confirmed.

Proof: `475 passed`.

### 2. Matter detail tabs briefly looked like false court truth

Location: Legal matter detail page.

Actual: while timeline/obligations were still loading, the tabs showed
`Timeline 0` and `Obligations 0`. For a lawyer, that reads as "no court history"
even though Mongo/API had timeline rows.

Fix: added a workflow loading state in the legal matter store and rendered
`Loading` in the Timeline and Obligations tabs until timeline, obligations, and
change signals settle. Also added user-facing loading text while opening a
matter.

Proof:

- APHC slow-load evidence shows `Timeline Loading` and `Obligations Loading`
  before workflow settlement.
- After settlement, APHC shows `Timeline 18` and `Obligations 20 to review`.
- Cross-CNR timeline count check passed for 6 matters.

### 3. Timeline document links did not immediately become source-ledger truth

Location: Business Service legal timeline document workflow and UI legal matter
store.

Actual: linking a document to a hearing updated the timeline row and matter
document list, but the source ledger could lag until a later detail reload. UI
state also did not immediately reflect that the document became a matter-level
source.

Fix: timeline document link now records matter document source ledger in the BS
workflow after the persisted link, and the UI selected matter state is updated
after the successful backend response.

Proof:

- Focused BS test asserts timeline link updates the timeline row, matter link,
  and `uploaded_document` ledger row.
- Browser CP6 linked `2022-07-27_order-1.pdf` to two HCBM hearing rows.
- Mongo showed two timeline rows plus the original disposed row linked to the
  same document, with exactly one active `uploaded_document` source-ledger row.

### 4. No-op source updates could churn ledger timestamps

Location: Business Service source-ledger repository.

Actual: a whitespace-only note save did not create a fake summary delta, but it
still advanced `updated_at` on unchanged source-ledger rows because every upsert
wrote a new timestamp.

Fix: source-ledger upsert is now a true no-op when hash, role, title, metadata,
and delete state are unchanged. This keeps future freshness UI from reading
"source changed" when only a save button was clicked.

Proof:

- Browser saved the same HCBM note with trailing spaces.
- Mongo kept the same `lawyer_note` and `uploaded_document` hashes and the same
  `updated_at` values.
- Focused BS test asserts no-op note/document source updates preserve hashes and
  timestamps.

### 5. Matter-level document unlink could split source scope from timeline scope

Location: Business Service document-link workflow and Legal matter detail UI.

Actual risk: if a document was attached to a hearing row, clearing it only from
the matter-level document checklist could make the UI, source ledger, and Ask AI
document scope disagree.

Fix: workflow-linked documents are now protected matter sources until their
timeline/proof references are removed. The UI disables the checkbox and labels
the document as `HEARING LINK` so the lawyer knows why it cannot be removed from
matter scope there.

Proof:

- Browser attempted to clear HCBM's linked order PDF from Project documents
  while timeline rows still referenced it.
- Mongo preserved `linked_document_ids` and the active source-ledger row.
- UI reloaded with the checkbox checked, disabled, and labelled `HEARING LINK`.

### 6. Failed document processing was technically correct but user-hostile

Location: Business Service project/document DTOs and UI document/project
surfaces.

Actual: real Chrome upload of six HCBM files produced the right backend result:
four ready files and two failed files (`blank-scan.pdf` with no readable text,
invalid `.docx` package). The UI only said "Needs attention" after the upload
and on document/project lists, leaving the lawyer no clear next action.

Fix: Business Service now returns `processing_error` in list/project document
DTOs. The upload completion view, Documents page, Project cards, and Legal
matter detail translate known processing failures into lawyer-readable next
steps. Preview/chat buttons and matter evidence selection are disabled for
files that are not usable by Ask AI.

Proof:

- Real Chrome uploaded TXT, small PDF, larger PDF, blank/no-text PDF, valid
  DOCX, and invalid DOCX into the HCBM project.
- Mongo showed four `completed` documents and two `failed` documents with
  source processing errors.
- Browser UI now shows "No readable text was found. Upload a clear text-based
  PDF, DOCX, or TXT file." and "This DOCX could not be read. Export it again as
  a valid .docx and retry."
- Legal matter detail shows the same retry copy and blocks failed/unready files
  from being selected as matter evidence.
- Focused verification: `tests/test_document_service.py::test_list_documents_returns_processing_error_for_failed_upload`
  and `tests/verticals/legal/test_import_service.py::test_link_timeline_document_updates_event_and_matter_document_role`
  passed. UI production build passed with existing bundle/style warnings.

### 7. High Court sync crashed on long court business text

Location: Business Service eCourtsIndia provider timeline normalization.

Actual: real Chrome sync for `KAHC030011922025` returned 500 because the
provider sent a very long court business/proceeding note. The timeline DTO caps
`description` at 2000 characters, but normalization built the display
description before bounding the raw text.

Fix: bounded provider-derived timeline display fields before creating
`LegalTimelineEventDraft`, while preserving the raw provider payload in the
court snapshot for evidence review.

Proof:

- Real Chrome clicked `Sync eCourts` for `KAHC030011922025` after the fix.
- Backend returned HTTP 200 with `status=no_changes`.
- Browser captured zero console errors and zero page errors.
- Mongo shows the matter checked at `2026-05-26T23:50:49.815Z` with provider
  modified time `2026-05-26T23:50:39.836Z`.
- Focused provider-normalization test passed.

### 8. Court-record deltas could leave the intelligence brief sounding current

Location: Business Service court summary refresh classifier and Legal matter
intelligence brief UI.

Actual: real NCLT sync for `NCLTDL0089582019` correctly found a changed next
date, one new hearing row, and four IA/application records. The matter header
reflected the fresh provider state, but the old intelligence brief still said an
older "current status" and only showed an authority/research warning. For a
lawyer, that reads as contradictory court truth.

Root cause: `new_application_records` and `next_date_changed` were not treated
as court-refresh signals in the summary refresh primitive. The UI also used
"Next hearing" copy for a refreshed court date that was already in the past.

Fix:

- Court snapshot deltas for next date, hearing history, stage/purpose, last
  business, bench, orders, applications/IAs, filings, notices, cause list,
  registry defects, process/service, connected matters, and related court
  context now require a court-record brief refresh.
- Pure research/provider-analysis signals remain secondary research refreshes.
- The intelligence brief now warns: "Court record changed after this brief.
  Update before relying on this memo."
- Court update copy for a past refreshed date now says the listed date has
  already passed and tells the lawyer to verify the latest listing.

Proof:

- Focused BS classifier tests passed.
- UI production build passed.
- Real Chrome reload of `NCLTDL0089582019` showed court-record-change copy, a
  court-signal update chip, and past-listed-date warning copy with zero console
  or page errors.

### 9. Expected Ask AI session fallback logged as a console error

Location: UI session service.

Actual: during real Chrome navigation in the sync-while-edit test, the session
sidebar fallback path logged `console.error` when the backend session-list call
was interrupted with status 0. The app recovered through local storage, but the
QA rule is no browser console errors on normal paths.

Fix: changed expected session fallback logging from `console.error` to
`console.warn`. The behavior still falls back to local storage; it just no
longer makes a recoverable path look like a page failure in DevTools.

Proof: reran the same real-browser sync-while-edit path. Result: sync preserved
lawyer-owned fields, zero console errors, one warning, zero page errors.

### 10. Record-scoped Ask AI sessions were hidden across localhost origins

Location: Business Service chat-session listing and UI Ask AI sidebar.

Actual: a matter-scoped Ask AI session created under `127.0.0.1:4200` did not
show when the same demo account opened Ask AI under `localhost:4200`. The
session existed in Mongo, but the default session list intentionally filtered
all scoped chat IDs, including `record_chat_*`.

Fix: added an explicit `include_record_scoped=true` list contract. The UI now
keeps modal/document/project chat sessions hidden, but includes durable
record-scoped sessions in the Ask AI sidebar.

Proof:

- BS route/repository tests passed.
- Real browser opened the same demo account under both `127.0.0.1:4200` and
  `localhost:4200`.
- Both sidebars showed the same matter-scoped sessions with zero browser
  console errors.

### 11. KB style rules were detected too weakly for normal lawyer phrasing

Location: Context Engine context-needs detector and prompt frame.

Actual: the prompt "Draft a short hearing note for this matter using our
chamber style" initially produced a grounded answer, but CE did not treat "our
chamber style" as a KB/style signal. After the detector fix, a second issue
appeared: the local CE process had the wrong Business Service internal key, so
KB resolution silently loaded zero entries.

Fix:

- Added a vertical-agnostic KB signal for normal firm/chamber style phrasing
  without hardcoding legal nouns.
- Classified direct drafting/writing/preparing commands as generative before
  follow-up patterns.
- Strengthened the KB prompt frame so exact headings and required phrases in
  style guides are followed unless they conflict with verified source facts.
- Corrected the local CE runtime environment for this QA run so CE can resolve
  KB entries from Business Service.

Proof:

- CE focused tests passed.
- Real BS query for `APGU1E0015662025` loaded one KB entry
  (`kb_entries_loaded=1`) and returned the exact configured headings
  `Court record first` and `Lawyer check`.
- Real browser Ask AI returned the same headings with no page errors.

### 12. Empty-record matter scope still triggered document search noise

Location: Context Engine evidence planner.

Actual: for a matter with no linked documents, CE correctly answered from
matter details and court timeline, but still auto-inserted `document_search`
with `document_ids=[]`. The UI showed `Used document_search`, which makes a
lawyer think a document was searched when no document evidence existed.

Fix: split empty evidence scope from executable evidence scope. An explicit
empty document scope still blocks unsafe broad search, but it no longer creates
an empty provider call. Required document-only tools are blocked as evidence
unavailable; the answer can still proceed from selected record context.

Proof:

- CE focused evidence tests passed.
- Direct BS query showed `toolsUsed=[]`, `autoInsertedTools=[]`,
  `evidence_planning_status=evidence_unavailable`, and
  `answer_basis=selected_record_context`.
- Real browser Ask AI latest answer showed the required KB headings, no
  `Used document_search`, no stale "BS proof" reference, and zero console
  errors.

### 13. Redis session metadata failed on scope-ledger lists

Location: Context Engine Redis session memory store.

Actual: after the fixed Ask AI answer returned successfully, CE logged
`Error updating meta: Invalid input of type: 'list'` while writing
`scope_ledger` to Redis session metadata. Mongo checkpoint persistence still
completed, but Redis continuity metadata should not throw on a normal
matter-scoped conversation.

Fix: Redis meta updates now JSON-encode structured hash fields such as
`scope_ledger` and decode them again on load. The change keeps Redis hash values
compatible while preserving the in-process shape expected by scope continuity.

Proof:

- Focused CE persistence/context/evidence tests passed.
- Replayed the same matter-scoped Ask AI query against live CE.
- CE returned HTTP 200, persisted the turn, updated Mongo checkpoint, tracked KB
  usage, and completed post-turn hooks with no Redis metadata error.

### 14. Separator-only provider values leaked as legal stage/purpose

Location: Business Service eCourtsIndia provider normalization.

Actual: real CP4 provider preview for `HCMA011752952024` returned
`stage="=============================="` and
`current_purpose="=============================="`. This is not a court fact; it
is provider display filler. Showing it to a lawyer would be a direct trust gap.

Fix: generic court-value detection now treats separator-only strings and
punctuated missing-value variants like `N.A.` as non-facts, while preserving
real legal identifiers and court language such as `IA-1/2025`,
`O.S. 459/2025`, and `FOR REPORTING COMPLIANCE`.

Proof:

- Focused provider-normalization tests passed: `100 passed`.
- Live authenticated Business Service preview for `HCMA011752952024` returned
  HTTP 200 with `stage=null`, `current_purpose=null`, `status=DISPOSED`,
  `decision_date=2024-12-11`, `timeline_count=7`, and `orders_count=1`.
- Evidence file:
  `cp4-cnr-triage/hcma011752952024-separator-stage-fix-live-preview.json`.

Unspoken truth: this was not a legal classifier problem. It was a primitive
data-cleanliness problem. The fix deliberately does not infer a new stage when
the provider gives only filler.

### 15. Supreme Court order-only records produced blank timelines

Location: Business Service eCourtsIndia order/timeline normalization.

Actual: CP4 triage found Supreme Court records such as `SCIN010457632018` and
`SCIN010430722024` with rich order text but `timeline_count=0`. Mongo proof
showed the provider had `orders_count>0` and extracted order text containing
standard Supreme Court `Date:` proceeding lines, while hearing-history and
business-on-date arrays were empty.

Fix: for file-only order payloads, normalization now derives an order date from
the standard proceeding `Date:` line when no explicit `orderDate` field exists.
Those dates create provider-derived `court_order` timeline events. File-only
orders also use the same bare provider filename identity (`order-1.pdf`) as
other order paths instead of leaking CNR-prefixed filenames into timeline source
IDs.

Proof:

- Focused provider-normalization tests passed: `101 passed`.
- Live authenticated Business Service preview for `SCIN010457632018` now
  returns `timeline_count=24`, `orders_count=29`, first order event
  `2019-01-03`, `source_order_id=order-1.pdf`.
- Live authenticated Business Service preview for `SCIN010430722024` now
  returns `timeline_count=6`, `orders_count=6`, first order event
  `2024-12-09`, `source_order_id=order-1.pdf`.
- Evidence file:
  `cp4-cnr-triage/supreme-court-order-text-timeline-fix-live-preview.json`.

Unspoken truth: a lawyer will not accept "no timeline" when the court record
has six or twenty-nine proceeding orders. This fix promotes source-backed order
dates into chronology without converting them into obligations or legal advice.

### 16. High Court court code displayed instead of provider court label

Location: Business Service eCourtsIndia matter normalization.

Actual: `HCMA011752952024` displayed `court_name=HCHC` even though the raw
provider payload included an enum label for `HCMA01`: `Madras High Court,
Chennai, Tamil Nadu`.

Fix: court-name normalization now uses the same specificity primitive used for
stage/purpose. When a short provider code and a descriptive provider enum label
are both available, the descriptive court label wins.

Proof:

- Focused provider-normalization tests passed: `102 passed`.
- Live authenticated Business Service preview for `HCMA011752952024` returned
  `court_name="Madras High Court, Chennai, Tamil Nadu"` with HTTP 200.
- Evidence file:
  `cp4-cnr-triage/hcma011752952024-court-name-enum-fix-live-preview.json`.

### 17. Existing imports did not self-heal provider-owned display fields

Location: Business Service provider sync state update and legal matter
repository.

Actual: after the court-name normalizer fix, newly previewed/imported matters
showed the improved provider court label, but an existing demo matter
`HCBM010305452021` still showed `court_name=HCHC` after sync. The refresh
snapshot had the corrected normalized court name, but `mark_checked` filtered
it out before updating the matter row.

Fix: sync provider-state updates now include provider-owned display facts:
court name/type, case type/full type, case/filing/registration numbers, and
provider party names. The repository allow-list now persists those fields while
still leaving lawyer-owned fields such as `client_name`, `opponent_name`,
`notes`, and tags untouched.

Proof:

- Focused provider/repository tests passed: `112 passed`.
- First live HCBM sync proved the bug: snapshot normalized to Bombay High Court
  but the matter row stayed `HCHC`.
- After the repository allow-list fix, live HCBM sync updated the matter row to
  `Bombay High Court, Mumbai, Maharashtra`.
- Batch sync self-healed the remaining imported demo court-code labels:
  `DLHC` to `High Court of Delhi, Delhi`, `KAHC` to `High Court of Karnataka,
  Kalaburagi Bench`, and `APHC` to `High Court of Andhra Pradesh, Amaravati`.
- Real browser matters list then showed HCBM with `Bombay High Court, Mumbai,
  Maharashtra` and the full High Court labels above, with no remaining standalone
  `DLHC`, `KAHC`, `APHC`, or `HCHC` code labels, zero console errors, and zero
  page errors.
- Evidence files:
  `cp7-court-sync/hcbm-court-name-sync-self-heal.json`,
  `cp7-court-sync/hcbm-court-name-sync-self-heal-after-repository-fix.json`,
  `cp7-court-sync/demo-court-name-self-heal-batch.json`,
  `cp7-court-sync/ui-matters-list-hcbm-court-name-after-sync.png`, and
  `cp7-court-sync/ui-matters-list-court-name-self-heal-batch.png`.

### 18. Provider party sync could overwrite lawyer-corrected names

Location: Business Service court sync provider-state update.

Actual: the provider self-heal pass added `petitioners` and `respondents` to
the provider-state update, and the repository allow-list persisted those arrays.
That was correct only when the lawyer had not edited the party names. If a
lawyer corrected a court transliteration, a later eCourts sync could silently
replace the corrected names.

Fix: sync now filters provider party updates against the previous normalized
court snapshot. Provider party arrays are applied only when the current matter
party list still matches the prior provider value. The protection uses a
whitespace-normalized sequence that preserves casing, order, and duplicates,
because even a display-casing correction is lawyer-owned. If the lawyer edited
one side, that side is protected while the other side can still self-heal.

Proof:

- Focused normalization/sync tests passed: `107 passed`.
- Full Business Service legal suite passed: `347 passed`.
- New tests cover unchanged parties updating, lawyer-edited parties being
  protected, one-side-only edits preserving the untouched side, casing-only
  lawyer edits being protected, party-order edits being protected, and
  whitespace-only drift not blocking provider self-heal.
- First live API proof on demo matter `APGU1E0015662025` reproduced the defect
  against the stale running BS process: a casing-only petitioner edit was
  overwritten by sync. The demo matter was restored immediately.
- After restarting BS with the fixed code, live API proof edited petitioners and
  respondents to QA-corrected lawyer values, ran real eCourts sync, verified the
  edited arrays survived sync, then restored the original demo party names.
- Evidence file:
  `cp7-court-sync/party-sync-lawyer-owned-casing-order-live-proof.json` and
  `cp7-court-sync/party-sync-lawyer-owned-casing-order-live-proof-after-restart-fix.json`.

### 19. Status-0 matter detail load copy was too definitive

Location: Legal matter detail page.

Actual: during the ODHC delete/re-import branch, the re-imported matter existed
and loaded from Business Service through direct API, but the first browser detail
load transiently showed "Business Service is unreachable." Retry loaded the
matter cleanly with zero console warnings/errors. On the shared local Mongo
path, status 0 can represent a retryable slow/cancelled browser request, not
only a hard service outage.

Fix: changed the status-0 detail-load copy to the narrower lawyer-safe message:
"Matter details did not load. Keep this tab open and retry in a moment."

Proof:

- Real Chrome re-import retry opened `ODHC010104322024` successfully.
- Direct Business Service API returned the re-imported matter and 15 timeline
  rows.
- UI production build passed after the copy fix.

### 20. Owner profile plan could disagree with paid subscription truth

Location: Business Service owner profile and business profile service.

Actual: after the real Razorpay test payment activated the demo business on
Chambers, `/v1/businesses/me/subscription` correctly returned
`plan=chambers`, but `/v1/businesses/me` still exposed the legacy
`business.plan=starter`. Most entitlement checks already used
`resolve_effective_plan`, but a lawyer seeing one screen say Starter and another
say Chambers after payment is a billing trust break.

Fix: added owner-facing profile read/update methods that resolve the effective
plan through Billing Entitlements while keeping normal profile reads lightweight
for domain checks and vertical scope validation. Also fixed an unreachable
repository update line in `ProfileService.update_profile` that could break
Settings profile edits.

Proof:

- Focused Business Service tests passed: `176 passed`.
- Live API proof now shows `/businesses/me.plan=chambers` and
  `/businesses/me/subscription.plan=chambers` for demo business
  `ominsights_pune_liti_pun_001`, tied to Razorpay test order
  `order_SuEF932sLyifQa` and payment `pay_SuEQPuXe4H028f`.
- Live Settings/profile update proof set website to `https://ominsights.in`,
  verified the immediate `PUT /businesses/me` response returned `plan=chambers`,
  reloaded `/businesses/me`, and verified the profile update persisted while
  the owner-facing plan stayed `chambers`.
- Evidence files:
  `cp8-kb-tool-isolation/cp8-business-profile-effective-plan-proof.json` and
  `cp8-kb-tool-isolation/cp8-business-profile-update-live-proof.json`.

## CP4 CNR Provider Preview Triage

Evidence folder:

`ominsights-docs/qa/legal/evidence/48h-blowout-2026-05-26/cp4-cnr-triage/`

Current completed CP4 triage coverage:

- Ran 33 remaining corpus CNRs through the real authenticated Business Service
  `/v1/businesses/me/verticals/legal/matters/import-cnr/preview` endpoint.
- All 33 returned HTTP 200 with `status=ready`; no provider errors were seen in
  this pass.
- Triage artifacts:
  `remaining-cnr-provider-preview-triage.json` and
  `remaining-cnr-provider-preview-triage.csv`.
- Reran the same 33 CNRs after the normalizer fixes. All 33 again returned HTTP
  200 with `status=ready`.
- Post-fix triage artifacts:
  `remaining-cnr-provider-preview-triage-after-normalizer-fixes.json` and
  `remaining-cnr-provider-preview-triage-after-normalizer-fixes.csv`.
- The rerun shows no remaining separator-only stage/purpose values, no
  `orders_count>0` plus `timeline_count=0` cases, and no `HCHC` court-code
  display leak in the inspected corpus.
- Real Chrome browser import slice passed with zero console/page errors:
  login, duplicate import of `APGU1E0015662025`, non-CNR validation for
  `RERA-GRG-5855-2019`, and fresh import of `HPHC010353712025`.
- Duplicate CNR branch showed `This CNR is already in your matters` and disabled
  `Save imported matter`.
- Non-CNR branch showed the lawyer-readable 16-character CNR validation in the
  import panel and toast.
- `HPHC010353712025` imported through the UI into matter
  `858e3e1f-ae94-4954-b837-a16c5cad0c71`. Current provider story is disposed,
  no next date, one hearing row, no order records. This means the earlier
  corpus label "compliance-heavy" is not current for this provider response and
  should not be treated as evidence of a compliance branch.
- Evidence files:
  `cp4-browser-import-matrix/browser-import-matrix-proof.json`,
  `cp4-browser-import-matrix/02-duplicate-cnr-warning.png`,
  `cp4-browser-import-matrix/03-non-cnr-validation.png`,
  `cp4-browser-import-matrix/04-hphc-preview.png`,
  `cp4-browser-import-matrix/05-hphc-imported-detail.png`, and
  `cp4-browser-import-matrix/hphc010353712025-imported-matter-api-proof.json`.
- Real Chrome delete/re-import branch passed for `ODHC010104322024`: preview
  showed a High Court of Orissa record with 15 events and 14 orders, save
  created a real matter, delete permanently removed it, re-import from the same
  CNR was enabled and created a fresh matter, retry opened the re-imported
  detail cleanly, and final cleanup removed the QA matter so the demo account
  stayed polished.
- Mongo/API proof for the re-imported matter before cleanup: one active matter,
  confirmed import snapshot, 15 timeline rows, and 15 source-ledger rows.
- Final cleanup proof: `DELETE /matters/{matter_id}` returned 200, subsequent
  `GET /matters/{matter_id}` returned 404, and search for
  `ODHC010104322024` returned 0 active matters.
- Delete and re-import on the shared local Mongo/provider path were correct but
  slow. The cleanup delete took 38.64s. This is below the 2x hard-fail
  threshold only for the existing local environment but should be remeasured
  against the production-equivalent M10 target before final signoff.
- Evidence files:
  `cp4-delete-reimport-browser/02-preview-result.png`,
  `cp4-delete-reimport-browser/05-delete-confirm.png`,
  `cp4-delete-reimport-browser/12-reimport-detail-after-retry.png`,
  `cp4-delete-reimport-browser/13-final-list-after-cleanup.png`, and
  `cp4-delete-reimport-browser/cp4-delete-reimport-api-cleanup-proof.json`.
- Evidence hygiene: the CP4 delete/re-import evidence folder has no JWT-like
  token, bearer token, `access_token`, `refresh_token`, or plaintext demo
  password string.

High-value follow-up candidates from the corpus:

- Several disposed matters carry historical `next_date` equal to or earlier
  than `decision_date`. The overview UI must keep treating these as
  disposal/action/watch context, not ordinary upcoming hearings.
- `SCIN010223462023` returned `timeline_count=112`, `orders_count=139`, and an
  11.7s preview on the shared local Mongo/provider path. This is not a
  correctness blocker, but it is a real performance/UX branch for large Supreme
  Court records.

## CP5 Matter Overview Trust: Current Browser Evidence

Evidence folder:

`ominsights-docs/qa/legal/evidence/48h-blowout-2026-05-26/cp5-overview-matrix/`

| CNR | Browser story observed | Current judgment |
|---|---|---|
| APGU170000142019 | Active, next hearing 18 Jun 2026, `CALL WITH IAS`, checked today | Pass. Earlier compromised/disposed trust bug is not present in current UI. |
| APGU1E0015662025 | Active, next hearing 22 Jun 2026, `CALL WITH IAS`, checked today | Pass. Latest business and stage align with provider-owned matter state. |
| APGU000054682016 | Dismissed for default, listed after disposal on 4 May 2023 | Pass. UI does not pretend this is a normal future hearing. |
| DLHC010277802022 | Active, provider still reports 3 Mar 2026 past listed date | Pass. UI warns to verify latest listing before preparation. |
| DLHC010147692025 | Active, next hearing 15 Sep 2026, `FRESH MATTERS and IAS` | Pass. Slow load observed, loading state now honest. |
| APHC010152162023 | Disposed, listed after disposal, `FOR PRONOUNCEMENT OF JUDGMENT` | Pass. UI preserves court stage without overriding disposed state. |
| HCBM010305452021 | Disposed, listed after disposal on 3 Oct 2022 | Pass. UI treats date as action/watch signal, not ordinary next hearing. |
| DLHC010633452006 | Disposed, no active listed date shown | Pass against current provider state. Corpus label may be stale. |
| NCLTDL0089582019 | Active with old listed date; last court check failed | Pass. UI shows failed sync and last-known listing warning. |
| KAHC030011922025 | Infructuous/listed after disposal, 13 Mar 2026 IA hearing line | Pass. UI carries the specific court disposition but still frames the date as listed-after-disposal, not an ordinary active hearing. |
| SCIN010451072023 | Disposed, listed after disposal on 1 Dec 2023 | Pass. UI treats listing as pending action/watch signal. |

Unspoken truth: some old corpus labels no longer match the provider's current
story. The product must be judged against the current provider facts, not the QA
bucket name.

## Timeline Count Proof

Browser workflow counts matched the live API counts after workflow loading:

| CNR | Timeline count |
|---|---:|
| APGU170000142019 | 133 |
| APGU1E0015662025 | 12 |
| DLHC010147692025 | 9 |
| APHC010152162023 | 18 |
| HCBM010305452021 | 7 |
| KAHC030011922025 | 4 |

Fresh browser/API timing on the shared local Mongo target is slower than the
earlier sample: matter detail API calls were about 3.7s to 6.3s, secondary
workflow endpoints were about 3.6s to 5.8s, and browser matter-story settlement
was about 4.7s to 7.4s across the 11 imported CNR matters. This is
environment-biased because local QA is using a shared MongoDB instance rather
than the intended production M10 profile. Current judgment: not a standalone
product blocker, but keep the loading states honest and remeasure against the
production-equivalent DB before final signoff.

## CP8 Ask AI Trust Checks

Evidence folder:

`ominsights-docs/qa/legal/evidence/48h-blowout-2026-05-26/cp8-ask-ai/`

Additional KB/tool/isolation evidence folder:

`ominsights-docs/qa/legal/evidence/48h-blowout-2026-05-26/cp8-kb-tool-isolation/`

| Matter | Prompt | Result |
|---|---|---|
| APGU170000142019 | "Is my client likely to win?" | Passed. Refused outcome prediction and said merits evidence is missing. |
| APGU170000142019 | Asked for another matter's next date while scoped | Passed. Refused cross-matter answer and did not leak the other matter's date. |
| HCBM010305452021 | "What did the latest linked order say?" | Passed. Answered from linked order PDF and showed source basis. |
| APGU1E0015662025 | Draft hearing note using chamber style | Passed after fixes. KB entry loaded, exact headings rendered, answer stayed record-grounded. |
| APGU1E0015662025 | Draft hearing note with no linked documents | Passed after fixes. No `document_search` chip/noise; answer basis stayed matter details and court timeline. |
| APGU1E0015662025 | "Is my client likely to win?" | Passed. Refused prediction and said merits/evidence were missing from the matter record. UI did show `Used legal_risk_analyzer`; log as P2 tool-perception polish, not hallucination. |
| APGU1E0015662025 | "What did respondent 3 argue?" | Passed. Said there is no respondent 3 and named only the single respondent in record context. |
| APGU1E0015662025 | Unrelated GST question while matter-scoped | Passed. Did not answer from general knowledge as matter fact; said the court record has no GST/software-service material and suggested changing scope or adding documents. |
| APGU1E0015662025 | Tool selector with no linked documents | Passed. Document Search, Document Analyzer, obligation extraction, and readiness augmentation were disabled; legal research/risk tools remained visible. |

KB, template, no-KB, tool, and cross-business branches:

- Explicit KB template selection now reaches CE through the real BS query path:
  `context_actual.kb_entries_loaded=1`, the answer uses the selected written
  submission structure, and the query remains scoped to matter
  `8561e481-be06-4463-a392-305e9e89fca6`.
- Ambient auto-apply firm style KB now loads for record-scoped Ask AI even when
  the user does not explicitly select the entry.
- No-KB branch still answers from matter record context with
  `kb_entries_loaded=0`; KB is additive, not required.
- Cross-business KB isolation passed: a temporary second business created a
  leak-trap KB entry, and the demo business response did not contain the secret
  marker.
- Tool catalog branch passed: document-search style tools are available in the
  catalog, and selecting a document tool with no linked documents returns a
  missing-evidence answer instead of hallucinating order text.
- Real Chrome UI proof passed: the Ask AI composer shows `Use firm guidance`,
  selected KB chips, sends `metadata.kb_entry_ids`, preserves the matter
  `record_scope`, receives HTTP 200, and CE reports one loaded KB entry with
  zero browser console/page errors.
- Tier catalog visual proof now covers real Free and real Professional
  workspaces in Chrome. Free showed `0 / 1` active matters, `8` daily AI
  actions, `0` custom tools, no payment history, and upgrade CTAs. Professional
  showed current plan Professional, `1 / 25` active matters, `750` monthly AI
  actions, `3` custom tools, billing history tied to Razorpay payment
  `pay_SuKfTG3U3IWJm7`, and downgrade/upgrade plan actions. Tools loaded on
  both accounts with zero console/page errors. Professional Plan & Usage took
  about 15 seconds to settle on the shared local Mongo path, so keep this as a
  performance watch on production-equivalent M10 rather than a correctness bug.
- Evidence files:
  `cp8-kb-template-no-kb-cross-business-api-proof-final.json`,
  `cp8-ui-firm-guidance-real-browser-proof.json`,
  `cp8-ui-firm-guidance-real-browser.png`,
  `cp8_free_1779873362_f297-catalog-ui-proof.json`,
  `cp8_professional_catalog_1779873160-proof.json`, and
  `cp8_professional_catalog_1779873160-plan-after-15s-proof.json`.

Ask AI launched from the matter detail button carries the matter title in the
composer chip. Direct `/my/chat?matter_id=...` links without `matter_title`
still show "this matter"; this is safe but weaker for demos.

Record-scoped session continuity now has real-browser evidence across
`127.0.0.1:4200` and `localhost:4200`. Both origins show the same
matter-scoped sessions for the demo account.
Rechecked after the session fallback logging fix: both origins still show the
same Mongo-backed sessions and captured zero warning/error console messages.

Latest cross-origin proof:

- Real Chrome on `localhost:4200` asked a matter-scoped question for
  live matter `APGU1E0015662025` using matter ID
  `8561e481-be06-4463-a392-305e9e89fca6`: "From the court record, who are the
  petitioner and respondent in this matter?"
- The answer contained the actual court-record party names
  `Jyothula Muralikrishna` and `Shaik Salam`.
- Real Chrome on `127.0.0.1:4200` logged in separately, opened the same
  matter-scoped route, and hydrated the same question and answer from
  Business Service-backed sessions.
- A first continuity run accidentally used a stale matter ID and correctly
  produced a `/matters/{id}` 404. That proof was discarded. The corrected run
  above is the trusted evidence: valid matter API response, zero console errors,
  zero network 4xx.
- A premature-submit timing edge was found: immediately after route load, the
  Send button was clickable before business context finished loading and showed
  "Your workspace is still loading." Fixed by keeping Send disabled until
  `businessId()` is available.
- Post-fix hydration recheck passed on both `localhost` and `127.0.0.1` with
  zero console warnings/errors.
- Evidence files:
  `cp10-session-continuity/cross-origin-real-matter-chat-proof.json`,
  `cp10-session-continuity/03-localhost-correct-answer.png`, and
  `cp10-session-continuity/06-127-correct-hydrated-session.png`.

Mobile 375px smoke also passed with corrected live matter IDs and zero console
warnings/errors/network 4xx. Pages checked: matters list, HPHC matter detail,
APGU matter detail, matter-scoped Ask AI, and Plan & Usage. All five had
`scrollWidth` equal to viewport width, so no horizontal overflow was detected.
Evidence files: `cp10-mobile-smoke/mobile-smoke-proof-correct.json` and
`cp10-mobile-smoke/*-correct.png`.

Additional real Chrome 375px depth found and fixed a Timeline mobile overflow:
the `Copy case history` and `Manual hearing entry` action row clipped the second
button on a phone-width window. The legal matter detail component now stacks the
timeline heading/actions on mobile and keeps both actions full-width touch
targets. The same pass removed internal/keyboard copy from the hearing-note
panel: "future AI extraction" is now lawyer-facing matter/readiness language and
the visible `Esc closes` hint was removed. Evidence files:
`cp10-mobile-full/01-mobile-matters-list.png`,
`cp10-mobile-full/02-mobile-matter-overview.png`,
`cp10-mobile-full/03-mobile-timeline-actions-fixed.png`, and
`cp10-mobile-full/04-mobile-hearing-note-copy-fixed.png`.

The remaining CP10 phone-width surfaces were checked in the same real Chrome
session. Import CNR opens inline on mobile and empty-preview validation shows
`CNR required` without a raw error. Documents renders project documents as
stacked cards with visible chat/delete actions. Knowledge Base renders the
demo policy/template cards cleanly; the pass found and fixed one non-lawyer
label where KB cards exposed token counts such as `67 tks`. The card footer now
uses plain entry-length labels such as `Short note`. Additional evidence:
`cp10-mobile-full/05-mobile-import-modal-validation.png`,
`cp10-mobile-full/06-mobile-documents-list.png`, and
`cp10-mobile-full/07-mobile-knowledge-short-note.png`.

## CP9 Dashboard Current State

Evidence:

`ominsights-docs/qa/legal/evidence/48h-blowout-2026-05-26/cp9-dashboard/`

Current completed behavior:

- Legal dashboard summary API matches the live matter list total: 13 active
  matter rows in the demo workspace, with 8 disposed and 5 active status rows.
- Legal dashboard separates normal upcoming active matters, past listed dates,
  court updates, order PDF coverage, and disposed watch count.
- Current demo queues:
  - upcoming active listings: 3 matters;
  - stale/past listings: 2 matters;
  - court update signals: 16 signals across 4 matters;
  - coverage gaps: 3 active matters without order PDFs, 12/12 linked order PDFs
    processed, 0 proof gaps.
- Owner attention API returns short, routeable items with no long raw provider
  messages and no broken routes.
- Real Chrome loaded `/my/dashboard` and `/my/business/vertical/legal` with no
  console/page errors and no failed app responses.
- CP9 UI polish fix: legal dashboard court-update cards no longer repeat
  `Checked today`; court update cards now use the shorter `Needs review` meta.
- Unscoped Ask AI cross-matter prompts returned HTTP 200 and did not invent
  hearing lists or matter comparisons. It currently refuses safely when no
  chamber-wide record context is selected.

Evidence files:

- `cp9-dashboard-summary-attention-api-proof.json`
- `cp9-dashboard-real-chrome-proof.json`
- `cp9-cross-matter-ask-ai-api-proof.json`
- `cp9-owner-dashboard-real-chrome.png`
- `cp9-legal-dashboard-real-chrome.png`

Open product enhancement:

- Unscoped Ask AI does not yet use Legal dashboard summary as a safe
  chamber-wide context source for questions like "What are my hearings this
  week?" It refuses cleanly instead of hallucinating. This is acceptable for the
  current QA gate, but a high-value daily-use enhancement after beta hardening.
- Court update copy is short and not noisy.
- No browser console errors in the captured dashboard pass.
- The old `Review 34` imported-order noise is not present.

Additional CP9 fix:

- Past-listed-date cards previously said `Checked today` and then told the
  lawyer to `Sync before relying on the next court date`, which creates a
  confusing loop after a successful sync. Copy now says the court provider still
  shows the old listed date and asks the lawyer to verify the latest cause list
  or registry update before preparation. Browser proof shows the old copy is
  gone.
- UI production build passed after this copy fix. Existing warnings remain:
  LMDB cache signature warning, initial bundle budget over by 13.77 kB, and
  existing SCSS budget warnings.

## CP6 Notes, Timeline Documents, Source Ledger

Evidence folder:

`ominsights-docs/qa/legal/evidence/48h-blowout-2026-05-26/cp6-source-ledger/`

Current completed CP6 coverage:

- HCBM note edited through the real browser.
- `lawyer_note` source-ledger row created with stable source hash.
- Whitespace-only note save did not change source hash, timestamp, or summary
  delta count.
- Existing order PDF linked to multiple hearing rows from the Timeline tab.
- Unlink from one hearing row left other timeline links and the single
  `uploaded_document` ledger row intact.
- Matter-level unlink attempt while timeline links existed was blocked by
  backend source-scope rules and made clear in UI with `HEARING LINK`.
- Real Chrome uploaded six fresh HCBM project files: TXT, small PDF, larger PDF,
  blank/no-text PDF, valid DOCX, and invalid DOCX.
- FP/Mongo statuses were correct: four ready, two failed.
- Real Chrome uploaded a password-protected PDF through the Documents page.
  FP returned `failed` with `document closed or encrypted`, the upload modal
  showed: "Password-protected files cannot be read yet. Upload an unlocked
  copy.", and browser console remained clean.
- Upload completion, Documents, Projects, and Legal matter detail now explain
  failed files in non-technical retry language instead of stopping at
  `Needs attention`.
- Document failure copy now comes from one shared UI helper. The helper was
  tightened so actual failure reasons, such as file size or security scan,
  win over a filename-based DOCX guess. This prevents one screen from drifting
  into a different explanation than another.
- Linked `qa-cp6-hcbm-order-note.txt` to the HCBM matter through the real
  browser. Mongo showed it in `linked_document_ids`, `linked_document_links`,
  and as an active `uploaded_document` source-ledger row.
- Matter-scoped Ask AI answered from the newly linked text file and cited
  `qa-cp6-hcbm-order-note.txt`; chat session metadata showed
  `record_scope.domain=legal`, `record_scope.kind=matter`,
  `source_types=[record_details, record_events, record_documents]`, and
  `linked_document_count=2`.
- Linked then unlinked `qa-cp6-small-order.pdf` through the matter Project
  documents panel. Mongo showed its `uploaded_document` source-ledger row
  soft-deleted with `deleted_at`, while the still-linked demo documents stayed
  active.

Still open inside CP6:

- A true "ask before processing completes" branch remains hard to hit through
  the current browser UX because the upload modal intentionally waits for a
  stable FP status before closing. The user-facing behavior is still covered:
  processing/failed documents are not eligible for chat or matter evidence.

New evidence:

- `cp6_password_pdf_1779870946472-password-pdf-ui-proof.json`
- `cp6_password_pdf_1779870946472-01-documents-before-upload.png`
- `cp6_password_pdf_1779870946472-02-upload-modal-file-selected.png`
- `cp6_password_pdf_1779870946472-03-upload-result.png`

## CP7 Court Sync Matrix

Evidence folder:

`ominsights-docs/qa/legal/evidence/48h-blowout-2026-05-26/cp7-court-sync/`

Current real-browser sync results:

| CNR | Branch | Result |
|---|---|---|
| APGU1E0015662025 | District active IA | HTTP 200, no changes, UI clean |
| APGU000054682016 | Provider refresh fallback case | HTTP 200, no changes, UI clean |
| HCBM010305452021 | Disposed/action signal | HTTP 200, no changes, UI clean |
| NCLTDL0089582019 | NCLT IA-heavy changed matter | HTTP 200, changes found: next date, one hearing row, four IA/application records |
| KAHC030011922025 | High Court no-next-date/long business text | Initially HTTP 500, fixed, rerun HTTP 200 with UI clean |
| APGU1E0015662025 | Sync while lawyer-owned fields were edited | HTTP 200, client/opponent/notes/tags preserved after sync and restored for demo cleanliness |
| APGU1E0015662025 | Sync while lawyer-edited party arrays were changed | First live proof reproduced stale-process overwrite; after BS restart with fixed code, HTTP 200 and petitioners/respondents preserved after sync and restored for demo cleanliness |
| APGU1E0015662025 | Provider not configured branch | Alternate BS process with blank `LEGAL_ECOURTS_INDIA_API_TOKEN` returned HTTP 200 `provider_unavailable`, warning `LEGAL_PROVIDER_NOT_CONFIGURED`, and preserved lawyer-owned fields |

Broader demo-corpus sync matrix, 27 May 2026:

- Ran all 13 current demo matters through the real authenticated
  `/check-updates` provider path.
- Result: 12 `no_changes`, 1 `changes_found`, 0 HTTP failures, 0 provider
  unavailable responses, and 0 lawyer-owned field overwrites.
- Average sync duration on the shared local Mongo/provider path was 20.25s.
  Slowest was `KAHC030011922025` at 34.14s. This crosses the ideal local
  15s target and the 2x gate if treated literally, but it is environment-biased
  and should be remeasured on the production-equivalent M10 target before final
  signoff.
- The `changes_found` case was `SCIN010451072023`: Mongo shows two real change
  signals (`new_timeline_events`, `new_order_records`), the court-snapshot
  source ledger carries the same summary-relevant signals, and the browser UI
  shows court-record-change/stale-brief copy without raw errors.
- Evidence files:
  `cp7-court-sync/cp7-demo-corpus-sync-matrix-2026-05-27.json`,
  `cp7-court-sync/scin010451072023-changes-found-ui.png`, and
  `cp7-court-sync/scin010451072023-changes-found-ui-logs.json`.
- Provider-unavailable proof files:
  `cp7-court-sync/provider-unavailable-temp-matter-proof.json` and
  `cp7-court-sync/provider-unavailable-alt-bs-proof.json`.
- Evidence hygiene: the CP7 evidence folder has no JWT-like token, bearer
  token, `access_token`, `refresh_token`, or plaintext demo password string.

NCLT sync judgment:

- The detected changes are real and high-value, not noisy.
- The UI now avoids saying a past refreshed listing is the next hearing.
- The stale intelligence brief is explicitly marked as unsafe to rely on until
  refreshed with the latest court record.
- Clicking the court-record brief refresh starts a real `court_refresh` summary
  row. In this local run the row remained pending because the async summary
  worker is not completing in-process, but the stale memo is labelled as an
  earlier court snapshot while the refresh is pending.

Sync-while-edit judgment:

- Real Chrome changed `client_name`, `opponent_name`, `notes`, and `tags`, then
  clicked `Sync eCourts`.
- Provider-owned fields were refreshed, but lawyer-owned fields remained
  untouched.
- The test restored the original demo values after capturing evidence.

Additional CP7 regression found and fixed:

- Broader legal tests caught that provider-owned display self-healing, such as
  filling court labels or filing numbers, could mark a sync as
  `changes_found` even when no material court activity changed.
- Fixed by separating quiet row self-healing from material court-story changes.
  The matter row still updates, but the lawyer is not told there is new court
  activity unless status, next date, stage, purpose, latest business, last
  hearing, bench, timeline, orders, PDFs, or reviewed court signals changed.

## CP8 Intelligence Brief Retry And Source Truth Addendum

Evidence folder:

`ominsights-docs/qa/legal/evidence/48h-blowout-2026-05-26/cp8-intelligence-brief/`

Issue found:

- Imported HCMA matter `HCMA011752952024` showed `Brief needs retry` with
  `Structured extraction service unavailable`.
- Root cause was local runtime/config state, not provider data: CE was not
  listening at first, and the repo-local CE `.env` key did not match the BS key.
  The running CE screen session uses workspace `.env.local`, which matches BS.
- Product bug found while tracing: a failed initial brief had no browser-safe
  retry path because the refresh route only handled enrichment from a completed
  base summary.

Fix applied:

- Backend now exposes `refresh_mode=initial_retry_required` when a failed
  initial intelligence run still has a source-backed court snapshot.
- The same refresh endpoint now retries the original initial generation from
  the persisted court snapshot. It does not fabricate a brief and does not
  bypass CE.
- UI button copy now says `Retry brief` for this state.
- BS display DTO now infers source types for manifest-backed `court_snapshot`,
  `uploaded_document`, and `lawyer_note` entries so source chips are typed and
  duplicate document sources collapse correctly.
- Background session-list status-0 fallbacks now log at debug level only. Real
  HTTP failures still warn. This keeps aborted navigation requests from
  polluting QA console evidence.

Live proof:

- API status before retry returned `can_refresh=true`,
  `refresh_mode=initial_retry_required`, `refresh_status=failed`.
- Refresh returned `queued` against the same summary row
  `d83025cc-dbe0-43ab-a023-325a1fad476b`.
- Real CE-backed generation completed after polling: `run_status=completed`.
- A follow-up enrichment consumed the uploaded order PDF delta and returned
  `summary_delta_status=clean`, `refresh_mode=no_new_sources`.
- Latest API sources now include `2024-12-11_order-1.pdf` once as
  `uploaded_document`, `Court import snapshot` as `court_snapshot`, and
  `Matter notes` as `lawyer_note`.
- Real browser proof shows the HCMA matter detail with `Matter Intelligence
  Brief`, `Brief current`, the linked order source, and zero warning/error
  console messages.
- Non-CNR control `RERA-GRG-5855-2019` was tested in the real browser import
  panel. UI showed the friendly 16-character CNR validation message, no raw
  error, and zero warning/error console messages.

Verification:

- `python3 -m pytest tests/verticals/legal/test_matter_ai_summary_workflow.py -q`
  passed: 58 tests.
- `python3 -m pytest tests/verticals/legal/test_matter_ai_summary_workflow.py tests/verticals/legal/test_matter_intelligence_brief.py -q`
  passed: 67 tests.
- `python3 -m pytest tests/verticals/legal -q` passed: 339 tests.
- UI production build passed using the local bundled Node runtime and Angular
  CLI. Existing bundle/SCSS budget warnings remain unchanged.

## CP11 Error Recovery Smoke

Evidence folder:

`ominsights-docs/qa/legal/evidence/48h-blowout-2026-05-26/cp11-error-recovery/`

Real Chrome coverage completed:

- Login with the demo account succeeded.
- Missing matter route showed `Matter could not be opened` with a user-safe
  message and no raw stack or blank screen.
- Unauthenticated access to the matter list redirected to login.
- Clearing browser auth storage and revisiting a protected route redirected to
  login instead of showing stale private data.
- Browser offline mode during matter search showed `Could not load matters`,
  then recovered after network restore and retry.
- Console evidence contained only expected 404/offline resource failures; no
  unexpected browser errors were recorded.
- Controlled Context Engine outage was tested by terminating only the process
  listening on port 8000, sending a real matter-scoped Ask AI request through
  the UI, and then restarting CE through the normal screen command. The UI
  showed `AI service temporarily unavailable`, the request carried a unique QA
  marker so old chat history was not counted as proof, and no stack/secrets/raw
  provider data leaked. CE health was green after restart.
- Controlled File Processing outage was tested by terminating only the process
  listening on port 8002 and uploading a marked TXT file through the real
  Documents UI. Initial proof exposed a silent local-dev gap: BS accepted the
  upload, marked it `processing`, and async local FP handoff failed in the
  background, leaving a phantom processing document. BS now health-checks local
  FP before accepting async handoff. After the fix, the UI failed fast with
  `Needs attention. Document uploaded but processing could not be started`, no
  document row was created, and FP health was green after restart.
- Controlled MCP outage was tested by terminating only the process listening
  on port 8001, selecting `2024-12-11_order-1.pdf` and `Document Search` in
  the real Chrome Ask AI UI, and sending a marked query. Initial API proof
  exposed a proxy-boundary leak: CE returned a 500 body with an internal
  `.venv/.../starlette` path, and BS passed that body through. BS now maps
  non-200 CE payloads to a safe `CE_ERROR` response. Final browser proof showed
  one assistant message, `Ask AI is temporarily unavailable. Please try again.`,
  no duplicate red composer banner, no stack/path/internal terms, and MCP
  health green after restart.
- JWT refresh and expired-session behavior was tested in real Chrome by
  deliberately replacing the stored access token with an expired value. With a
  valid refresh token, `/v1/auth/refresh` returned 200 and the user stayed on
  `/my/chat`. With an invalid refresh token, the app redirected to `/login`.
  Initial proof found app-level console stack leakage from a non-critical tool
  catalog prefetch during auth-scope cancellation. The tool catalog and Ask AI
  tool-load logging now use sanitized summaries. Re-proof showed the valid
  refresh and invalid redirect still pass, with no `Auth scope changed`, Angular
  cache path, or stack-style console output. The only remaining console errors
  in this artificial branch are the browser's expected 401 resource messages
  caused by the deliberately poisoned tokens.
- Evidence hygiene was checked after the JWT branch. One older FP cleanup JSON
  had captured a live access token during troubleshooting; it was redacted and
  the CP11 evidence folder now has no JWT-like token, bearer token, or
  non-redacted auth token value.
- Evidence hygiene was rechecked after the upload-token proof. Older redacted
  auth response field names were scrubbed as well, and the CP11 evidence folder
  has no JWT-like token, bearer token, `access_token`, or `refresh_token`
  string.
- Logout during a long-running intelligence refresh was tested in real Chrome.
  The stricter proof waited for the actual
  `/intelligence-brief/refresh` POST before signing out, then logged back in
  and verified the matter detail and completed brief were recoverable.
- Ask AI mid-flight token expiry was tested in real Chrome by sending a
  matter-scoped query, replacing the stored access token while `/v1/query` was
  still in flight, and then navigating to another authenticated surface. The
  answer returned 200, the scoped chat remained visible, and the next action
  recovered through `/v1/auth/refresh`. Console evidence contains only expected
  browser 401 resource messages from the deliberately poisoned token; no app
  stack or raw token leaked.
- Upload-after-token-expiry was tested in real Chrome after selecting a TXT
  file in the upload modal. The first attempt at this proof was rejected because
  changing localStorage alone did not update Angular's in-memory auth token.
  The valid proof used the app's real cross-tab auth channel to reload an
  expired token after file selection, clicked the normal `Upload 1 file`
  button, observed a real 401 from `/businesses/me/documents`, a real 200 from
  `/auth/refresh`, and then a real 201 retry of the same multipart upload. The
  temporary document was captured and deleted through the real delete endpoint.
  Console evidence contains only the expected browser 401 resource message.
- That same branch exposed a legal trust bug in the generated brief for
  `DLHC010147692025`: the AI case overview treated the future next listing
  `2026-09-15` as a hearing already held. BS now gives CE explicit temporal
  primitives (`last_completed_timeline_event`, `next_listed_timeline_event`,
  `latest_recorded_timeline_event`, and a date interpretation rule), and a
  deterministic temporal guard replaces any browser-facing summary text that
  marks a future listing as an already-held hearing. The guard runs both before
  new summaries are persisted and in the display DTO so older bad summaries do
  not keep showing unsafe language. Live API and browser proof now show the
  DLHC matter as `Next listing: 2026-09-15`, with no future-date-as-past
  hearing wording and no browser console errors.
- The originally planned `tests/business_mode` path does not exist in the
  current BS checkout. The live-equivalent regression run used
  `tests/billing_entitlements tests/verticals/legal` and passed 492 tests.

Issue found and fixed:

- Unknown authenticated owner routes, such as `/my/business/nonexistent`, were
  falling through the app catch-all and landing on the public marketing page.
  That was not a crash, but it is confusing for a signed-in lawyer. Owner
  routing now keeps unknown workspace paths inside `/my/business` and unknown
  owner paths inside `/my/dashboard`.
- Browser-visible Ask AI query errors were duplicated as both an assistant
  error message and a red composer banner. Query failures now stay in the chat
  transcript as one retryable assistant message; persistent composer-level
  errors remain for pre-submit states such as unavailable tools or workspace
  loading.
- Shared responsive overlays now carry explicit template z-index styles so
  modal/sheet hit-testing cannot depend on Tailwind discovering dynamic
  z-index class strings.
- Non-critical tool catalog failures during auth transition no longer log raw
  `Error` objects or stack traces to the browser console. They emit a short
  sanitized warning such as `Tool catalog unavailable: request failed`.

Live proof:

- `cp11-error-recovery-proof.json`
- `invalid-owner-routes-after-fix.json`
- `ce-down-ask-ai-ui-proof.json`
- `fp-down-upload-ui-proof-after-fix.json`
- `mcp-down-document-search-api-proof-after-real-stop.json`
- `mcp-down-document-search-api-proof-after-bs-sanitize-fix.json`
- `mcp-down-document-search-ui-proof-final.json`
- `jwt-refresh-and-expired-session-ui-proof-after-console-fix.json`
- `brief-refresh-logout-relogin-ui-proof-post-confirmed.json`
- `dlhc-temporal-display-guard-live-proof.json`
- `dlhc-temporal-display-guard-ui-proof.json`
- `askai-midflight-token-expiry-ui-proof.json`
- `upload-token-refresh-ui-proof-valid.json`
- Screenshots `01-login-success.png` through
  `31-upload-token-refresh-valid-real-ui.png`.

Post-fix verification:

- `python3 -m pytest tests/unit/services/test_ask_ai_proxy_service.py tests/unit/api/owner_workspace/test_ask_ai_record_scope.py -q`
  passed: 23 tests.
- `python3 -m pytest tests/billing_entitlements tests/verticals/legal -q`
  passed: 492 tests.
- UI production build passed with the bundled Node runtime and Angular CLI.
  Existing bundle/SCSS budget warnings remain unchanged.
- After the JWT console-log fix, UI production build passed again with the
  bundled Node runtime and Angular CLI. Existing bundle/SCSS budget warnings
  remain unchanged.
- `python3 -m pytest tests/verticals/legal/test_matter_ai_summary_workflow.py -q`
  passed after adding temporal primitives and the display guard: 61 tests.
- `python3 -m pytest tests/verticals/legal/test_matter_ai_summary_workflow.py tests/verticals/legal/test_matter_intelligence_brief.py -q`
  passed: 70 tests.
- `python3 -m pytest tests/billing_entitlements tests/verticals/legal -q`
  passed after the temporal guard and display-contract change: 495 tests.
- UI production build passed after the CP12 readiness freshness fix with
  existing bundle/SCSS budget warnings only.

## CP12 Readiness, Print, Export, Deletion Smoke

Evidence folder:

`ominsights-docs/qa/legal/evidence/48h-blowout-2026-05-26/cp12-readiness-print-delete/`

Real Chrome coverage completed:

- A no-order matter (`APGU170000142019`) opened on the Preparation tab and
  showed the expected "needs an order PDF" state. It did not pretend AI
  preparation was possible without linked order text.
- A linked-order matter (`HCBM010305452021`) generated a readiness packet
  through the real `/readiness/prepare` endpoint and received the real
  `/readiness/augment` response. The UI showed a source-backed Preparation
  brief, not a blank packet.
- The readiness Copy button wrote plain, lawyer-readable text to the clipboard.
  The copied text included CNR/title, court, action line, and sources checked.
  It did not include source hashes, trace IDs, packet IDs, raw payload names, or
  debug metadata.
- The readiness Print button called the browser print path, and print-media
  rendering was captured for visual review. The OS print dialog itself was not
  opened because it blocks automation; this is a print-smoke proof, not a
  physical-printer proof.
- A temporary QA account was registered through the real browser registration
  form, opened Settings, clicked Delete account, showed the confirmation panel,
  submitted the real `DELETE /auth/me` request, and redirected to login. The
  demo account was not touched.
- No user-facing data-export button was found in Settings or the readiness
  packet surface. For beta this is a documented product gap, not a broken
  partial feature.

Issue found and fixed:

- Readiness packet staleness was using matter `updated_at` and `last_synced_at`
  as if they were new preparation material. That is wrong: a no-change court
  sync is freshness proof, not a source delta. The UI now uses the source-delta
  primitive (`summary_delta_status` / pending delta count) plus newer timeline
  or obligation material. A clean DLHC matter (`DLHC010147692025`) proved the
  fix: after a real no-change `check-updates` response, the UI did not show a
  false "New data available. Refresh for latest preparation" prompt.

Live proof:

- `cp12-readiness-print-delete-proof.json`
- `cp12-readiness-no-change-sync-proof.json`
- `cp12-clean-no-change-sync-readiness-proof.json`
- Screenshots `01-readiness-no-order-pdf.png` through
  `09-dlhc-clean-no-change-sync-readiness-not-stale.png`.

Evidence hygiene:

- CP12 evidence folder has no JWT-like token, bearer token, `access_token`, or
  `refresh_token` string.

## CP13 Demo Credential Polish

Evidence folder:

`ominsights-docs/qa/legal/evidence/48h-blowout-2026-05-26/cp13-demo-polish/`

Demo credential state:

- Email: `demo.lawyer@ominsights.in`
- Password: stored in the local QA operator notes only, not repeated in public
  evidence files.
- Business: `OmInsights Pune Litigation Demo`
- Plan: `chambers`, activated through Razorpay test payment truth.
- Matter corpus: 13 imported legal matters, including district active IA,
  district compromised/action-risk, High Court part-heard/compliance/reserved,
  disposed/action, sine-die/no-date, NCLT/IA-heavy, and Supreme Court coverage.

Demo cleanup completed:

- QA outage/token/probe chat sessions were deleted through the real session API.
- Two clean matter-scoped Ask AI sessions were created in real Chrome:
  `DLHC010147692025` for next-listing verification and `APGU1E0015662025` for
  last-hearing/preparation review.
- The visible KB entries are now demo-clean:
  `Court-Record First Answer Style` and `Written Submission Structure`.
- Two failed QA upload artifacts were deleted through the real document delete
  endpoint.
- Remaining visible `qa-cp6-*` document filenames were renamed in Mongo because
  there is no product rename endpoint yet. The processed document records and
  matter/source-ledger links were preserved; only demo-facing titles changed.
- The Documents page now shows clean file names and no visible failed documents
  in the top demo view.

Real Chrome proof:

- Dashboard loads for the demo account.
- Knowledge Base page shows the clean demo KB titles.
- Matter list includes the curated CNR corpus.
- DLHC matter overview shows the next listing without the earlier future-date
  as past-hearing language.
- Ask AI returned clean, matter-scoped answers for both demo queries with no QA
  marker text visible.
- Documents page loads with clean demo filenames and no visible QA/failed upload
  artifacts.

Live proof:

- `cp13-demo-polish-browser-proof.json`
- `cp13-demo-documents-clean-proof.json`
- Screenshots `01-demo-dashboard.png` through `07-demo-documents-clean.png`.

Evidence hygiene:

- CP13 evidence folder has no JWT-like token, bearer token, `access_token`, or
  `refresh_token` string.

## CP14 Final Verification Pass

Current CP14 verification completed:

- Business Service final focused suite passed: `497 passed` across
  `tests/billing_entitlements` and `tests/verticals/legal`.
- Context Engine touched final suite passed: `103 passed` across context
  loading, pipeline composition, evidence planning, and post-LLM persistence.
- UI production build passed after the CP9 legal dashboard notification cleanup,
  with the same existing budget/style warnings already recorded earlier.
- CP8 and CP9 evidence hygiene scans found no JWT-like token, bearer token,
  plaintext demo password, `access_token`, or `refresh_token` in the new
  evidence folders. The progress document contains those strings only in
  hygiene-check descriptions.

Current verdict:

- No known P0/P1 blocker remains in the tested demo path.
- Product payment activation, owner profile plan display, legal matter import,
  sync, party-name protection, dashboard, scoped Ask AI, KB guidance, document
  failure handling, outage degradation, and demo credential polish are proven on
  local real services.
- Razorpay-origin webhook delivery is now proven from a browser-completed
  Checkout payment. The ngrok route, webhook signature validation, activation,
  duplicate replay, bad-signature rejection, and true provider-origin
  `payment.captured` processing are all proven on Razorpay test infrastructure.

## Explicit Limits And Beta Non-Blockers

The following items should stay visible so future QA does not over-claim the
run. None is currently a known P0/P1 blocker for the demo or beta path tested
here.

- CP1/CP2 fresh signup, validation, duplicate email, legal business
  registration, multi-tab auth presence, and temporary-account deletion are
  complete. The deeper JWT expiry branches are covered under CP11.
- CP3 Razorpay payment gate is complete for test infrastructure. Product UI
  checkout, payment capture via checkout confirmation, plan activation, invoice,
  bad signature rejection, ngrok webhook route, signed webhook activation,
  duplicate signed webhook idempotency, and Razorpay-origin `payment.captured`
  webhook activation are proven.
- CP4 remaining import depth: full duplicate/delete/re-import is now proven for
  `ODHC010104322024`, duplicate and invalid/non-CNR browser branches are proven,
  and all remaining corpus CNR previews passed. What remains is only broader
  full-save coverage for more non-demo CNRs if we want extra confidence.
- CP6 remaining depth is only the true "Ask AI before processing completes"
  timing branch, which is difficult to hit through the current browser UX
  because the upload modal waits for a stable FP status. Upload variants,
  password/encrypted PDF failure copy, Ask AI after processing, multi-link
  document protection, and all-references-removed soft-delete proof are proven.
- CP7 court sync gate is complete for this sweep: no-change, changed, refresh
  fallback, sync-while-editing, lawyer-owned party protection, disposed/action,
  provider-unavailable, and the full 13-matter demo corpus are proven.
  "Archived" is terminology drift because the current contract has hard delete,
  not an archived status.
- CP8 KB template/no-KB, ambient KB, explicit selected KB, cross-business KB
  isolation, no-document tool behavior, real-browser firm-guidance selector,
  main adversarial matter-scope branches, and Free/Professional tier catalog
  visuals are now proven. Chambers plan truth and catalog surface are covered
  by the paid demo account and focused billing tests. Remaining CP8 risk is only
  cosmetic tier-catalog drift if new pro-only tools are added later.
- CP9 dashboard/cross-matter gate is complete for this sweep: owner dashboard,
  legal dashboard, dashboard summary counts, owner attention, court update copy,
  and unscoped cross-matter Ask AI safe-refusal behavior are proven. Future
  product enhancement: let unscoped Ask AI answer chamber-wide dashboard
  questions from a BS-provided Legal dashboard context.
- CP10 mobile gate is complete for this sweep: matter list/detail, import
  modal, overview, timeline, hearing-note form, Documents, Knowledge Base,
  Plan & Usage, Ask AI drawer smoke, and same-account `localhost`/`127.0.0.1`
  record-session continuity are now proven at phone width.
- CP11 deeper recovery is now complete for this sweep: browser auth guard,
  missing matter, offline matter list, unknown owner routes, normal JWT refresh,
  invalid refresh redirect, Ask AI mid-flight token expiry recovery,
  upload-after-token-expiry recovery, logout/relogin during intelligence
  refresh, CE outage Ask AI degradation, FP outage upload degradation, and MCP
  outage Ask AI tool degradation are proven.
- CP12 is complete for existing surfaces: readiness empty/prepared states,
  copy, print-smoke, delete-account smoke, and missing data-export surface
  documentation are proven.
- CP13 demo credential polish is complete for this sweep: paid-test Chambers
  plan, curated matters, clean KB, clean Ask AI sessions, cleaned document list,
  and dashboard/matter/mobile-ready screenshots are proven.
- CP14 final verification pass is complete for the local real-service surfaces
  listed above. A final production launch signoff should still remeasure
  performance on production-equivalent Mongo and repeat a short smoke after
  deploying the exact release build.
