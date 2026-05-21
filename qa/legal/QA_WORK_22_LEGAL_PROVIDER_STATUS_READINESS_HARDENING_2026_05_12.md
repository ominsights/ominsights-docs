# QA Work 22: Legal Provider Status and Readiness Display Hardening

Date: 2026-05-12

## Scope

Follow-up hardening after the timeline working-memory pass. This pass focused on provider-normalized truth that can silently damage lawyer trust: court status classification, CNR-prefixed order filename identity, and readiness packet display safety.

## Fixes Applied

| Severity | Issue | Fix |
|---|---|---|
| P1 | Common Indian court terminal statuses such as dismissed, decreed, withdrawn, abated, rejected, allowed, infructuous, acquitted, convicted, and transferred were not classified as disposed. | Expanded the canonical status classifier in Business Service so stale `next_date` values are not shown as active hearings for closed matters. |
| P1 | `STAY VACATED` could be classified as `stayed` because the old matcher used the broad word `stay`. | Added explicit stay-negation handling so vacated/refused/rejected/expired/lapsed/not-granted stays are treated as active before broad terminal or stay keywords run. |
| P1 | `normalize_court_status("STAY REJECTED")` and `is_disposed_court_status("STAY REJECTED")` could disagree after adding stay-negation terms, causing active cases to lose `next_date` during import. | Updated disposed-status helper to share the same negated-stay precedence and added adapter-level next-date preservation coverage. |
| P2 | CNR-prefixed order filenames were stripped with inconsistent regexes across adapter and order PDF service code. | Added a shared Legal provider identity helper for CNR filename prefix stripping and dedup keys. |
| P2 | The readiness `post_hearing_notes` section passed raw timeline event dicts to the UI. | Readiness now emits display-safe shaped note items and omits internal fields such as `business_id`, `matter_id`, `event_id`, and `is_active`. |

## Test Evidence

| Command | Result |
|---|---|
| `make verify` | Passed. App loaded with 136 routes. |
| `python3 -m pytest tests/verticals/legal/test_provider_normalization.py -q` | `46 passed` |
| `python3 -m pytest tests/verticals/legal/test_import_service.py -q` | `32 passed` |
| `python3 -m py_compile api/verticals/legal/models.py api/verticals/legal/provider_identity.py api/verticals/legal/adapters/ecourts_india_adapter.py api/verticals/legal/order_pdf_service.py api/verticals/legal/readiness_service.py` | Passed |
| `python3 -m pytest tests/business_mode tests/verticals/legal -q` | `225 passed` |
| `python3 -m py_compile api/verticals/legal/*.py api/verticals/legal/adapters/*.py api/v1/business_mode/*.py` | Passed |
| `npm run build -- --configuration=production` | Passed with existing SCSS budget warnings |

## Browser QA Evidence

| Scenario | Result |
|---|---|
| Matter detail route reload | Passed. Matter detail rendered with header, next hearing, readiness card, timeline/obligation tabs, and no console errors. |
| Prepare readiness packet from the browser | Passed. Packet generated and displayed `Post-hearing notes`. |
| Readiness display safety | Passed. Browser text search found `0` visible matches for `business_id`, `matter_id`, `event_id`, `is_active`, and `source_snapshot_id`; `Post-hearing notes` rendered lawyer-facing fields only. |
| Matter list direct route reload | Passed. `/my/business/vertical/legal/matters` rendered stats, filters, matter cards, `Today`/`This week`, and no console errors. |
| Duplicate CNR live browser retest | Not newly completed in this pass because Browser text entry hit the plugin virtual-clipboard limitation before CNR submission. Existing QA Work 21 browser evidence and backend tests remain the current evidence for duplicate-import behavior. |

## Remaining Future-Only Gaps

| Gap | Status |
|---|---|
| Stable source fingerprint independent of provider array index | Future sync-hardening. Current source refs include content digest plus index; works for current payloads but should improve before heavy scheduled refresh volume. |
| Timeline pagination/virtualization for 500+ events | Future performance hardening. Current 500-row backend cap is acceptable for beta but could feel heavy on old phones for very long matters. |
| Limitation countdown and court-holiday awareness | Future lawyer-safety feature. Not part of this fix pass, but still high product value. |
| Browser plugin text-entry issue during CNR preview QA | Tooling limitation, not product evidence. Use Chrome/Computer or API-driven QA for that exact flow in the next live CNR retest if needed. |

## Final Verdict

Provider status and readiness display are now materially safer for CE readiness. Closed-case status normalization is broader, vacated stays no longer get frozen as stayed, order filename identity is centralized, and readiness no longer leaks raw timeline internals into the UI. The remaining gaps are future hardening items, not blockers for the next CE layer.

## Follow-Up Learning

Classifier fixes must test every helper that consumes the same semantic rule, not just the public normalization method. In this pass, `normalize_court_status()` was correct before `is_disposed_court_status()` was corrected; the latter still drove `next_date` suppression. This lesson was promoted to `bs-playbook.md`, `bs-vertical-depth-lld.md`, and `architecture/LESSONS_LEARNED.md`.
