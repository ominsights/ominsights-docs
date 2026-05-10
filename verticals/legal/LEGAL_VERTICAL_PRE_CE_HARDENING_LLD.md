# Legal Vertical Pre-CE Hardening LLD

Status: current implementation contract
Last updated: 2026-05-10
Owner: Business Service Legal vertical

## 1. Boundary

CE and MCP are candidate producers. They do not write matter state, timeline rows, obligations, readiness packet sections, proof links, or review state directly.

Business Service is the Legal system-of-record gate:

1. Legal service derives matter scope, token budget, and idempotency key.
2. CE/MCP later produce candidate content.
3. Business Service validates each candidate through Legal-local validation.
4. Business Service stamps provenance and persists only safe candidate records.
5. Lawyers accept, edit, or dismiss candidates before they become trusted workflow inputs.

This keeps AI traceable, reversible, and separable from provider-imported or lawyer-authored content.

## 2. Provenance Model

Reusable provenance lives in `om-insights-business-service/models/provenance.py` as `ContentProvenance`.

Fields:

- `source_type`: `provider_import`, `user_manual`, `ai_extracted`, or `ai_enhanced`.
- `confidence`: `high`, `medium`, `low`, `cannot_determine`, or null for non-AI imported/user content.
- `source_snapshot_id`: provider snapshot reference when applicable.
- `source_document_ids`: exact source document IDs used by CE/MCP or the user action.
- `source_refs`: source refs such as page, chunk, timeline, action, or snapshot references.
- `extraction_run_id`: Legal AI extraction run that produced the candidate.
- `tool_slug`: MCP tool slug or CE operation slug.
- `source_model`: model name when safe to store.
- `prompt_version`: prompt/tool version when available.
- `extracted_at`: extraction timestamp.
- `metadata`: non-sensitive extra trace metadata.

Legal response models now carry provenance on timeline events, action/obligation ledger items, and readiness packet sections.

## 3. Review State

`ReviewState` is separate from Legal status.

Values:

- `ai_suggested`: CE/MCP produced the content and no lawyer has reviewed it.
- `confirmed`: provider-imported or user-authored content, or lawyer accepted the candidate.
- `user_modified`: lawyer edited AI content. Original AI text is preserved in provenance metadata.
- `dismissed`: lawyer rejected the candidate. It is hidden from active views but retained for audit.

Rules:

- Provider-imported content defaults to `confirmed`.
- User-created content defaults to `confirmed`.
- AI-created content defaults to `ai_suggested`.
- Editing AI content changes review state to `user_modified`.
- Dismissing AI content changes review state to `dismissed`.
- Re-extraction never changes `confirmed` or `user_modified` records.

## 3.1 Layer 2 Obligation State Contract

The product-level Layer 2 obligation model keeps four dimensions separate. Do not collapse them into one status field.

```text
review_status:    unreviewed | verified | edited | dismissed | cannot_determine
lifecycle_status: open | in_progress | completed | superseded
proof_status:     no_proof | proof_linked | proof_linked_unprocessed
relevance:        our_side | opponent_side | both | unknown
```

Mapping to the existing provenance/review model:

- AI-created candidates start as `review_status=unreviewed` and `ReviewState=ai_suggested`.
- Lawyer-verified candidates become `review_status=verified` and `ReviewState=confirmed`.
- Lawyer-edited candidates become `review_status=edited` and `ReviewState=user_modified`; original AI text remains in provenance metadata.
- Dismissed candidates become `review_status=dismissed` and `ReviewState=dismissed`; they are hidden from active views but retained/restorable.
- `cannot_determine` can be candidate-level when legal language is ambiguous or source-level when OCR/page coverage is weak.

`lifecycle_status`, `proof_status`, and `relevance` are not substitutes for review state. Examples:

- `verified + open + no_proof + our_side` is an active user-side obligation with no linked evidence.
- `verified + completed + proof_linked + our_side` is a lawyer-reviewed item marked done with evidence linked.
- `unreviewed + open + no_proof + opponent_side` is context and should not pollute the main task list.
- `cannot_determine + open + no_proof + unknown` remains visible as a review warning.

Layer 2 V1 must capture who the lawyer represents on the matter before relevance mapping. CE extracts `responsible_party`; Business Service maps that text against matter `client_role` into `relevance`.

Proof linking is lawyer-linked evidence, not compliance certification. Packet copy says `proof linked`, not `complied`, unless `lifecycle_status=completed`.

## 3.3 CE Extraction Prompt Guidance (For Implementation)

Indian court orders have a predictable structure that CE prompts must exploit:

1. **Operative portion is at the end.** Directions live in the last 1-3 paragraphs of an order, after the recital of facts and arguments. CE should weight the final section heavily.
2. **Direction language markers:** "It is directed that...", "Ordered that...", "Respondent shall...", "Petitioner is directed to...", "Let the matter be listed after...", "Subject to deposit of..."
3. **Non-direction language to ignore:** "Liberty to apply", "List on [date]", "Heard learned counsel", "Perused the record", "Registry to list/number/tag", "Put up on [date]"
4. **Conditional directions are single obligations:** "Stay granted subject to deposit of ₹5L within 4 weeks" = one obligation, not two.
5. **Directions to court staff are not party obligations:** "Registry to list", "Office to number", "Put up before roster bench" — ignore these.
6. **Indian legal prose mixes English with Hindi/regional terms:** "vakalatnama", "affidavit-in-reply", "written statement", "rejoinder", "surrejoinder" are standard terms, not noise.
7. **Date formats vary:** "within 2 weeks", "by 15.03.2025", "on the next date", "within one month from today" — CE must normalize relative dates against the order date.
8. **"Peremptory" / "last opportunity" / "positively" signal urgency:** These indicate the court is serious and non-compliance may have consequences. Mark these as high-priority candidates.

## 3.2 Layer 2 Source Coverage Contract

Timeline source coverage is multi-flag state:

```text
has_order
has_note
has_linked_docs
```

A hearing can have all three. UI can show one compact primary indicator, but CE/BS contracts must retain the richer state for packet coverage and debugging.

Provider `purpose_of_hearing` is a display hint only and must not produce obligation candidates.

Hearing notes are user-authored records:

- `source_type=user_manual`
- `trust_state=user_verified`

They are trusted as "your note says" and can be passed as context, but Layer 2 V1 does not extract obligations directly from hearing notes.

Readiness packet coverage must say what was analyzed and what was missing, for example:

```text
Based on 3 orders analyzed out of 15 hearings. 2 orders have no PDF.
```

If File Processing is pending for a linked proof document, the packet should say `Proof linked. Document not yet analyzed.`

Layer 2 extraction confidence is config-driven and label-based:

- `>=0.75`: candidate
- `0.60-0.75`: needs careful review
- `<0.60`: cannot determine

Do not show raw numeric confidence to lawyers.

## 4. Extraction Run Lifecycle

Legal AI extraction runs live in `vertical_legal_ai_extraction_runs`, managed by `LegalAIExtractionRunRepository`.

Run fields include:

- `run_id`
- `matter_id`
- `business_id`
- `tool_slug`
- `document_ids`
- `idempotency_key`
- `token_budget`
- `actual_tokens`
- `cost_units`
- `status`: `pending`, `completed`, `partial`, `failed`, or `superseded`
- `supersedes_run_id`
- `candidates_produced`
- `candidates_accepted`
- `candidates_dismissed`
- `degradation_level`: `none`, `partial`, or `full`
- `degraded_reason`
- `started_at`
- `completed_at`

Lifecycle:

1. `create_ai_extraction_run(...)` creates or returns the existing run for the idempotency key.
2. A same-key retry returns the existing run and must not duplicate candidates.
3. A changed document set creates a new idempotency key and a new run.
4. Completing a new run may supersede prior unreviewed `ai_suggested` candidates from the same tool/source.
5. Supersession must not touch `confirmed` or `user_modified` content.
6. Run completion records produced candidate count, actual tokens, cost units, degradation state, and completion time.

Indexes:

- Unique `idempotency_key`
- `business_id`, `created_at`
- `matter_id`, `status`

## 5. Validator Rules

`api/verticals/legal/extraction_validator.py` owns the Legal candidate validation gate.

Outcomes:

- `accepted`: candidate is safe to persist as reviewable AI content.
- `downgraded`: candidate is persisted with `confidence=cannot_determine` because source or certainty is weak.
- `rejected`: candidate is not persisted, and the reason is recorded/logged.

Reject:

- Empty content.
- Source document IDs not linked to the matter.
- Unparseable dates.
- Content that claims a verified/lawyer-approved state.

Downgrade:

- Ambiguous dates.
- Missing source refs.
- Low/cannot-determine confidence.
- Model uncertainty language such as "possibly", "unclear", or "cannot determine".

Accept:

- Clear content.
- Valid source document references within the matter-linked document scope.
- Source refs present.
- Parseable dates when dates are supplied.

The validator must never silently drop content. Every non-accepted candidate has a reason.

## 6. Matter Document Scope

`LegalService.get_matter_document_scope(business_id, matter_id)` returns the exact `linked_document_ids` for a matter.

Phase 3 CE/MCP Legal augmentation must use only that list for matter-scoped retrieval. Same-business documents linked to other matters are out of scope for the operation.

Current prerequisite before CE writes candidates:

- CE Legal operation request schema must carry linked `document_ids`.
- MCP `document_search` tool schema and handler accept `document_ids` and apply it as an enforced `$in` filter. An explicit empty list returns no results.
- Tests must prove matter A cannot retrieve matter B documents through matter-scoped Legal extraction.

## 7. Token Budget And Cost Contract

`LegalService.derive_token_budget(plan_code, action)` derives current Pre-CE budgets:

| Plan | Readiness augmentation | Obligation extraction |
|------|------------------------|-----------------------|
| Free | 4,000 | 2,000 |
| Starter | 8,000 | 4,000 |
| Professional | 16,000 | 8,000 |
| Chambers | 32,000 | 16,000 |
| Enterprise | unlimited (`-1`) | unlimited (`-1`) |

Rules:

- Budget comes from trusted backend plan state.
- UI does not supply or override budgets.
- CE must receive the budget with the operation request.
- CE must degrade gracefully if budget is exhausted.
- Business Service records actual tokens/cost units when CE/MCP returns them.

Current prerequisite before CE Phase 2:

- CE request/operation schema needs a typed `token_budget` or `max_tokens` field for Legal augmentation. Generic `metadata` can carry it today, but that is not an enforced contract.

## 8. Readiness Degradation Contract

Deterministic readiness packets remain the guaranteed fallback.

Readiness packet fields:

- `step_trace`
- `degradation_level`
- `degraded_sections`
- `degraded_reason`
- `ai_sections_included`
- `model_metadata`

Current deterministic packets set:

- `degradation_level = "none"`
- `ai_sections_included = false`
- `model_metadata.ce_invoked = false`
- `model_metadata.mcp_invoked = false`

If CE is unavailable or fails in Phase 3, `prepare_readiness_packet_with_ai(..., ce_available=False)` returns deterministic content with `degradation_level = "full"` and an AI-unavailable reason.

Expected Phase 3 behavior:

- CE timeout: deterministic packet plus full or partial degradation.
- CE partial response: persist only candidates that pass validation and mark degraded sections.
- CE error: no matter mutation, deterministic fallback.
- CE returns zero candidates: run completes honestly with zero candidates and no fake AI section.

## 9. CE/MCP Integration Prerequisites

Before CE-generated Legal candidates are persisted from live CE/MCP:

1. Add a typed CE Legal operation request contract carrying `tool_slug`, `matter_id`, `extraction_run_id`, `idempotency_key`, `token_budget`, and linked `document_ids`.
2. Add a typed CE Legal response contract carrying candidates, model name, token usage, degraded status, degraded reason, and zero-candidate status.
3. Ensure CE always passes Legal matter document scope into MCP `document_search.document_ids`.
4. Harden MCP template output-schema enforcement or keep Business Service parsing/validation as the only persistence gate.
5. Add cross-service tests for document scope, timeout degradation, partial responses, zero candidates, and malformed candidate output.

## 10. Verification Snapshot

Implemented and verified on 2026-05-07:

- Provenance model present.
- Review state lifecycle present.
- Extraction run repository and indexes present.
- Readiness packet step trace and degradation fields present.
- Legal AI extraction validator present.
- Matter document scope helper present.
- Token budget helper present.
- Deterministic degradation fallback present.
- Business Service Legal tests cover provenance, validation, scope, token budget, degradation, and idempotency.
