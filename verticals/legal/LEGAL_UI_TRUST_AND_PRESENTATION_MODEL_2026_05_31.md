# Legal UI Trust And Presentation Model

Status: current product guidance for the Legal Angular surface.
Last updated: 2026-05-31.

## Core Principle

Present information. Do not assert conclusions.

The Legal UI should behave like a careful Indian litigation file surface. It can organize the court record, lawyer notes, linked documents, hearing outcomes, and intelligence brief state. It must not make legal conclusions from provider data, local date math, color, or UI-only heuristics.

The unspoken truth: a confident UI chip can damage trust faster than a cautious empty state. Indian court data can be incomplete, stale, court-specific, or provider-shaped in surprising ways. A red or green badge should not imply more certainty than the source supports.

## Why This Exists

Problems 1 to 7 hardened the backend around source-backed facts, canonical court views, meaningful source-ledger deltas, user-triggered brief refreshes, observe-only AI quality checks, and leaner data storage.

Problem 8 applies the same trust model to the UI:

- Business Service owns truth, materiality, source status, and legal meaning.
- Angular owns display, interaction, loading states, and safe labels.
- Context Engine and MCP do not become UI truth sources.
- Raw provider payloads remain available for engineering/corpus learning, not normal lawyer-facing screens.

## Locked Trust Primitives

Use these meanings when designing or reviewing Legal UI:

- `source_seen`: a provider/uploaded source contains the fact.
- `source_checked`: Business Service checked the source and exposed a result.
- `user_confirmed`: a lawyer accepted, edited, completed, or confirmed the item.
- `ai_candidate`: AI suggested the item and it needs review.
- `cannot_determine`: checked material did not support a clear answer.
- `stale_or_needs_check`: source may be outdated or needs refresh.
- `technical_debug`: internal audit detail, not normal lawyer UI.

## Display Tone Rules

- Neutral: ordinary provider facts and checked source labels.
- Attention: check before relying, source mismatch, stale listing, AI candidate.
- Pending: processing, refresh, import, extraction, or document text pending.
- Failure: provider/API/system failure, not uncertain legal meaning.
- Confirmed: user-confirmed workflow state or successful system action.

Red and green are expensive trust signals. Use them sparingly.

## Copy Rules

Prefer:

- `Checked sources`
- `Found in checked source`
- `No source changes found`
- `Latest checked`
- `Listed today`
- `Past listed date`
- `No listed future date found in checked court records`
- `AI candidate - review before relying`
- `Not found in checked sources`

Avoid unless backend/lawyer action truly supports it:

- `Verified`
- `Current`
- `Urgent`
- `Critical`
- `Overdue`
- `Ready`
- `No legal work`
- `No hearing`

Provider date in the past is not automatically an overdue deadline. It is a past listed date unless it is a user-confirmed open obligation due date.

AI-suggested obligation dates should say `Suggested due date...` until the lawyer confirms or edits the direction. Use `overdue` only for confirmed open directions.

## Source Detail Policy

Normal lawyer UI may show:

- Court snapshot kind, checked date, provider, request kind.
- Human labels such as `Court snapshot`, `Court timeline`, `Court order record`, `Uploaded document`, `Lawyer note`.
- Provider warnings and source-family counts.
- “Not found in checked source” states.

Normal lawyer UI must not show:

- snapshot ids
- raw UUIDs
- hashes
- source paths
- source refs
- raw provider JSON
- normalized payload JSON
- internal run/job/action ids

Those details belong in logs, admin tooling, or engineering inspection. If a future admin UI exposes them, it must be explicitly gated and labeled as technical debug.

## Ask AI Record Scope

Ask AI should show what context was used, not claim legal completeness.

Good:

- `Answered from matter details, court timeline, checked directions, and linked matter documents.`
- `Linked matter documents are still processing.`

Avoid:

- `Verified directions`
- green success styling for record-context coverage
- implying the answer searched all legal reality

The browser sends typed selected context. Business Service resolves trusted record context. Context Engine executes against the trusted scope.

## Matter Detail Component Ownership

The Legal matter detail page should keep moving toward a thin orchestration shell:

- `matter-date-banner` owns the hero date display and must avoid UI-only urgency.
- `matter-court-updates-panel` owns source-change notice copy and never decides materiality.
- `matter-overview-panel` owns case-at-a-glance presentation only.
- `matter-court-orders-panel` owns court-order metadata display only.
- `matter-documents-panel` owns linked-document status display and selection.
- `matter-preparation-panel` owns hearing-preparation packet rendering.
- `court-evidence-drawer` owns the source evidence inspection surface.
- `src/app/verticals/legal/presentation/*` owns reusable trust/date/source/readiness display helpers.

The parent matter detail page may still coordinate loading, mutations, tab state, and store calls. Future splits should target timeline, obligation review, proof linking, and hearing-note capture next. Do not move Business Service truth decisions into these components while splitting.

## Review Checklist

When touching Legal UI, inspect for:

- UI-only urgency from dates.
- red/green chips around provider facts.
- raw source ids or JSON in lawyer-facing templates.
- local regex or local scoring that labels something as important, critical, verified, or ready.
- empty states that imply absence in real court history instead of absence in checked OmInsights records.
- duplicate date/source/trust display helpers outside `src/app/verticals/legal/presentation`.

## Future Learning Loop

Review production support notes and lawyer feedback monthly:

1. Find UI states lawyers found misleading.
2. Check whether the issue was backend source truth, UI copy, visual tone, or missing source detail.
3. If source truth is missing, improve Business Service source packets or normalization.
4. If UI overclaimed, update Legal presentation helpers and this document.
5. If the issue is court/provider-specific, add corpus evidence before changing product language.

Corpus growth can improve labels, source coverage, and backend confidence. It cannot prove legal merits, replace lawyer judgment, or make provider facts universally current.
