# Legal Matter Obligation Review Workflow

Status: current implementation reference as of 2026-06-05.

This note documents the new matter-level obligation review workflow. It replaces
the visible order-PDF-only obligation extraction UX with a source-backed review
queue across the matter record, lawyer notes, hearing outcomes, linked files,
representation context, and existing obligations.

## Product Invariant

An obligation is not trusted merely because AI extracted it. The system may
suggest source-linked candidates, but readiness preparation should treat only
lawyer-verified or lawyer-edited obligations as confirmed matter state.

The visible product flow is:

1. Lawyer clicks `Review sources` on the matter obligations tab.
2. Business Service builds a bounded matter obligation packet from current
   sources.
3. Context Engine is called for one explicit structured extraction tool:
   `legal_matter_obligation_extraction`.
4. Business Service validates every candidate against allowed source refs.
5. Candidates land in the action ledger as unreviewed obligations.
6. Lawyer confirms, edits, or dismisses each candidate.
7. Readiness preparation consumes confirmed or edited obligations, not raw AI
   candidates.

## Ownership

Business Service owns the user-facing truth:

- request and status endpoints
- matter source packet construction
- idempotency keys
- source packet hash proof
- candidate validation
- action ledger merge behavior
- readiness-facing trusted obligation state

MCP owns the data-driven tool definition:

- explicit-only tool metadata
- prompt and output schema
- optional scoped evidence contract
- no document-text hydration for matter-scale review

Context Engine owns orchestration only:

- structured extraction call
- tool execution using the explicit active tool list
- response envelope returned to Business Service

UI owns presentation and local polling:

- `Review sources` button
- compact review filters
- paged obligation list
- small confirm/edit/dismiss actions
- no CE/MCP/Lambda/schema wording in user-facing copy

## Backend Contract

Routes under Business Service Legal:

- `GET /matters/{matter_id}/obligations`
  - supports `include_dismissed`, `review_status`, `lifecycle_status`,
    `source_type`, `limit`, and `offset`
  - returns `{ obligations, page: { limit, offset, total } }`
- `POST /matters/{matter_id}/obligations/review`
  - request: `{ idempotency_key?, force_rerun? }`
  - returns `{ obligation_review_run }`
- `GET /matters/{matter_id}/obligations/review-status`
  - returns latest `{ obligation_review_run }`

The old `POST /obligations/extract` order-document endpoint and MCP
`legal_order_obligation_extraction` seed tool were removed. The matter-level
review route above is the only product obligation extraction entrypoint.

Court import/refresh no longer creates low-confidence "review this order"
obligation placeholders. Provider orders and downloaded PDFs remain source
material; lawyer-visible AI obligation candidates are produced only by an
explicit matter-level obligation review run.

## Source Packet Rules

The packet schema is `legal_matter_obligation_packet_v1`.

Required rules:

- use original matter sources only
- external legal research is not allowed
- previous intelligence brief is orientation only
- every candidate must cite refs from `allowed_source_refs`
- non-document refs such as `lawyer_note`, `hearing_outcome`,
  `court_snapshot`, and `representation_context` are valid evidence refs
- uploaded document chunks are optional, not required

The packet includes a stable `source_manifest_hash` and `packet_hash`.
Bookkeeping fields such as `linked_at`, `updated_at`, historical linked/updated
fields, and generated `context_id` are excluded from obligation-review hashing.
This keeps request and worker packet proof stable when the source content has
not changed.

## Merge Rules

Action ledger candidate merge behavior:

- New candidate with no matching group/source signature creates a new
  unreviewed action row.
- Matching unreviewed or cannot-determine candidate updates in place.
- Matching verified or edited row is not rewritten. Business Service updates
  only `last_seen`, run id, and source support fields.
- Successful reruns supersede prior unreviewed AI suggestions that were not
  refreshed by the new run.
- Structured `source_refs` remain on the obligation row for UI display.
- `provenance.source_refs` remain string keys for the shared provenance model.

## Production Invariants

- Court order source tracking rows may exist for PDF/download readiness, but
  they must use `is_obligation: false` and must not appear in obligation,
  readiness, proof-link, review, or dashboard obligation queries.
- SQS worker start is an atomic claim. Duplicate delivery of a `started`,
  terminal, or already-claimed run must return without calling CE again.
- The worker treats the stored extraction run as the identity source of truth.
  Message `matter_id`, `source_packet_hash`, and optional idempotency key must
  match the stored row before the worker reads matter sources or calls CE.
- SQS FIFO group and deduplication ids are bounded hashes of matter scope and
  idempotency key. Raw tenant, matter, or packet strings must not be used as
  FIFO ids because AWS caps those fields at 128 characters.
- Terminal extraction rows are immutable to late worker failures or
  completions. A stale poison message must return the current terminal row, not
  rewrite status, tokens, candidate counts, or degraded reason.
- The worker checks `packet_hash` before CE and again after CE returns. If
  matter sources change while CE is running, the run fails closed and writes no
  candidates.
- Immediate queue-send/config failures mark the run failed and do not record
  entitled usage. Runs are charged only once they are actually queued or
  started.

## UI Behavior

The matter obligations tab shows:

- headline counts: items to review and confirmed items
- one compact `Review sources` action
- filters for Review, Confirmed, Due soon, and Cannot determine
- first page of loaded obligations with `Show more` and `Load older items`
- small row actions: Confirm, Edit, Dismiss
- source labels such as court record, hearing note, matter notes, or linked file

The UI should not gate source review on linked order PDFs. Linked files may
improve extraction, but court record and lawyer-authored matter context are also
valid sources.

## Tests Added

Business Service:

- obligation request queues without order-PDF gating
- worker accepts a non-document matter-note source ref
- source packet hash is stable across request and worker rebuild
- reviewed obligation rows are not overwritten by later AI review passes
- unreviewed candidates update in place
- internal order-source tracking rows stay hidden from obligation workflows
- queue send failures mark the run failed without recording usage
- duplicate worker delivery does not invoke CE twice
- source changes during a CE call fail closed before candidate persistence
- reruns supersede prior unreviewed AI suggestions

MCP:

- `legal_matter_obligation_extraction` is explicit-only
- packet is required
- evidence chunks are optional
- `document_texts` is not used
- candidates require source refs

UI:

- API contract test covers paged obligations, review request, and review status

## Risks To Watch

- Long-running matters can accumulate many obligations. Keep server pagination
  and compact filters as first-class behavior.
- Source refs must stay exact. Do not allow CE or MCP to invent source IDs.
- Readiness must not silently consume unreviewed AI candidates.
- Packet hashes must stay content-stable; do not add volatile timestamps or
  generated trace IDs to the hash payload.
- User-facing copy should remain calm and source/action oriented.
