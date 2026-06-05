# Legal Vertical Pre-CE Hardening LLD

> STALE WARNING (2026-06-05): Linked-order obligation extraction sections in
> this LLD are historical. Current runtime uses matter-level
> `POST /obligations/review` and MCP `legal_matter_obligation_extraction`; the
> old `/obligations/extract` endpoint and `legal_order_obligation_extraction`
> seed tool were removed.

Status: historical reference; obligation extraction sections are not current runtime truth
Last updated: 2026-05-12
Owner: Business Service Legal vertical

Current state: Layer 2 linked-order obligation extraction and Readiness Augmentation V1 are implemented locally behind BS validation. The active configured MCP tool catalog has been reseeded from `om-insights-mcp-servers/.env` and the local MCP cache was invalidated. Any separately serving MCP runtime still needs cache/process refresh and browser QA before release.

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

Layer 2 V1 must capture the exact court-listed party or parties represented by
the lawyer before relevance mapping. CE extracts `responsible_party`; Business
Service maps that text against matter `representation_context` first and uses
`client_role` only as a manual-matter fallback.

Proof linking is lawyer-linked evidence, not compliance certification. Packet copy says `proof linked`, not `complied`, unless `lifecycle_status=completed`.

Obligation Intelligence V1 adds advisory judgment fields to the same extraction call:

```text
lawyer_action
obligation_kind
relevance
urgency_reason
non_compliance_risk
appears_repeated
likely_already_addressed
is_obligation
```

Rules:

- `lawyer_action` is the short task headline for review cards. Cap it at 80 characters, trim at a word boundary, and keep original court wording in `description`.
- LLM-provided relevance is advisory. Business Service remains authoritative by mapping `responsible_party` against matter `representation_context`; `client_role` is only a fallback when no representation context exists.
- `is_obligation=false` and pure disposition facts are rejected; mixed disposition/direction candidates are downgraded for careful review.
- `likely_already_addressed=true` is not auto-hidden. It downgrades the candidate so the lawyer can decide without duplicate noise becoming trusted fact.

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
9. **Use matter context for judgment, not authority:** Capped timeline descriptions, existing obligations, order sequence, and party-role guidance help the model identify repeated directions, urgency, likely duplicates, and whose side must act. Business Service still validates every candidate before persistence.
10. **Disposition is not obligation:** "Appeal dismissed for default without costs" is a lifecycle fact unless the order also directs a party to do something. The prompt must mark pure dispositions as non-obligations, and the validator must reject them.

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
7. If the automatic base idempotency key failed and a retry later completed for the same matter/tool/document scope, later normal clicks replay the latest completed/partial/pending run instead of creating another timestamped retry.
8. Prior unreviewed AI suggestions are superseded only after the replacement run completes or partially completes. Failed replacements leave the previous visible state intact.

Indexes:

- Unique `business_id + idempotency_key`
- `business_id`, `created_at`
- `matter_id`, `status`
- `business_id + matter_id + tool_slug + document_scope_key + started_at`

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
- Explicit `is_obligation=false`.
- Pure disposition facts without an actionable party direction.

Downgrade:

- Ambiguous dates.
- Missing source refs.
- Low/cannot-determine confidence.
- Model uncertainty language such as "possibly", "unclear", or "cannot determine".
- Mixed disposition/direction text.
- `likely_already_addressed=true`.

Accept:

- Clear content.
- Valid source document references within the matter-linked document scope.
- Source refs present.
- Parseable dates when dates are supplied.

The validator must never silently drop content. Every non-accepted candidate has a reason.

## 6. Matter Document Scope

`LegalService.get_matter_document_scope(business_id, matter_id)` returns the exact `linked_document_ids` for a matter.

CE/MCP Legal extraction and readiness augmentation must use only that list for matter-scoped retrieval. Same-business documents linked to other matters are out of scope for the operation.

Current Legal Phase 2 behavior:

- Business Service sends exact ready linked order `document_ids` with the extraction request.
- CE preserves an explicit empty list as an empty scope; it does not widen to all business documents.
- MCP `document_search` and the template document resolver enforce document scope and tenant scope before reading chunks. An explicit empty list returns no results.
- Business Service validates every candidate against the run's ready document IDs, not merely all documents linked to the matter.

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

Current Legal Phase 2 behavior:

- CE structured extraction accepts `token_budget`, records the effective budget, and applies it as execution policy for result/evidence caps and model output caps where supported.
- MCP template execution receives `token_budget` and uses it to bound resolved document evidence and model output tokens.
- Enterprise `-1` remains unlimited at the Business Service contract, while CE maps it to a safe operational maximum for a single synchronous extraction run.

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

Current Readiness Augmentation V1 behavior:

- Deterministic packet generation remains first and useful without CE/MCP.
- AI augmentation is a separate structured extraction path using `legal_readiness_augmentation`.
- The AI scope is limited to `last_order_summary`, `next_hearing_preparation`, and `missing_untrusted_inputs`.
- Business Service validates and merges AI sections only after source/trust checks.
- CE timeout/error returns deterministic packet plus explicit degradation.
- CE partial response persists only sections that pass validation and marks degraded sections.
- CE returns zero usable sections honestly; no fake AI section is generated.

## 9. CE/MCP Integration Status

Implemented for the Legal Phase 2 golden path on 2026-05-12:

1. Business Service calls CE structured extraction with `response_mode=raw_json`, active tool, run/request ID, matter metadata, exact `document_ids`, and `token_budget`.
2. CE bypasses final answer synthesis for raw structured extraction and returns MCP tool `structured_data` as-is. Malformed/non-JSON output becomes a failed structured response.
3. MCP `legal_order_obligation_extraction` is a template tool seeded from `seed_tools.py` with Indian court-order extraction rules, `document_ids`, `token_budget`, and enforced `output_schema`.
4. MCP multi-document resolution reads only scoped document chunks and applies tenant filters.
5. Business Service validates scope, dates, content, source refs, confidence, and provenance before persistence.
6. Release activation requires seeding the target `mcp-server.tools` collection and invalidating or restarting the running MCP tool cache before browser QA.
7. Extraction source coverage includes `coverage_estimate` where CE/MCP can determine analyzable source coverage; BS preserves it on runs/candidates and UI copy must never imply complete extraction.
8. Dismissed AI candidates stay out of the active obligation ledger but remain retrievable/restorable through the audit/dismissed-items path.
9. Obligation Intelligence V1 is active on the same call: capped timeline descriptions and party-role guidance are included in the query; MCP may return advisory judgment fields; Business Service persists only validated fields with provenance.
10. `lawyer_action` is capped consistently at 80 characters with word-boundary trimming, and original court wording remains available for verification.
11. Configured MCP seed activation has been run from `om-insights-mcp-servers/.env` against the active `mcp-server` database; local MCP cache invalidation succeeded. Separate deployed MCP runtimes still need cache/process refresh before target browser QA.

Remaining production-scale prerequisites:

- Move long-running extraction to async/polling or a background workflow if real P95 latency approaches API/front-door timeout.
- Add stale pending-run repair for interrupted synchronous requests.
- Record normalized cost units in the usage ledger once CE/MCP returns provider-cost details consistently.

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

Additional Legal Phase 2 golden-path verification on 2026-05-12:

- Business Service: `python3 -m pytest tests/business_mode tests/verticals/legal -q` -> 229 passed.
- Context Engine focused structured extraction tests -> 22 passed.
- MCP scoped resolver/template extraction tests -> 25 passed.
- Angular production build passed with existing SCSS budget warnings only.
- Browser QA on matter `APGU000054682016` proved linked order PDF extraction, AI candidate review, exact replay on repeated extraction, no duplicate candidate growth, and transition from pending review to confirmed obligation.
- Local MCP seed activation was verified for `legal_order_obligation_extraction`, including running `scripts.seed_tools` against `mcp-server` and invalidating the running tool cache.
- Phase 2 plan cleanup verified that dismissed candidates are restorable, the readiness UI surfaces the beta "Did we miss anything important?" prompt, and `coverage_estimate` is present in the active MCP output schema.
- Obligation Intelligence V1 focused verification: BS legal import/extraction tests -> 59 passed; MCP legal order tool contract tests -> 2 passed; configured MCP seed and local cache invalidation reran after the `lawyer_action` 80-character schema alignment.
