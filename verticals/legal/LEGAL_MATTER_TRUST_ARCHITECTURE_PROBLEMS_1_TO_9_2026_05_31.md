# Legal Matter Trust Architecture: Problems 1-9.1

Status: current design reference, not implementation law  
Date: 2026-05-31
Owners: Business Service Legal vertical, Context Engine structured extraction path, MCP Legal tool seed

This document explains the trust architecture built across Problems 1 to 9, the remaining risks, and how future real CNR corpus analysis should deliberately improve the system.

## Product Thesis

For Indian legal matters, wrong confident data is worse than missing data.

The Legal product therefore uses a layered trust model:

1. Fresh provider check before import truth.
2. Lean trusted court facts for UI and persisted matter fields.
3. Raw-source canonical diffing for provider changes.
4. Meaningful source-ledger deltas for AI brief refresh status.
5. User-triggered, delta-aware intelligence brief refreshes.
6. Observe-first Legal intelligence QA with deterministic rules and an LLM faithfulness judge.
6.5. Matter-scoped Ask AI selected-record working memory that reuses trusted Business Service context without making CE vertical-specific.
7. Lean, owned, bounded Legal Mongo state with raw provider payload corpus preservation before test-data cleanup.
7.1. Field-level compaction so source evidence stays in snapshots/source indexes while permanent matter rows avoid duplicated debug payload.
8. Lawyer-facing UI presents source-backed information without confident visual assertions it cannot prove.
9. Court facts and lawyer representation facts are separate: imported matters require exact court-listed party selection before save.
9.1. Internal diagnostics are not lawyer-facing trust copy: schema repair, parser, CE/MCP, File Processing, and raw exception details stay in metadata/logs, while UI receives allowlisted outcome notices.

Raw provider payloads are retained as evidence memory for audit, diffing, and future pattern learning. They are not dumped directly into UI or Legal brief prompts. New patterns must first become deterministic extractors, source-view identity rules, source-ledger fingerprints, or curated source-linked AI evidence.

## Code Breadcrumbs

Short risk maps are also documented in package `__init__.py` files so future agents see the boundary before editing the code:

| Problem | Inline breadcrumb | Why it exists |
|---|---|---|
| Problem 1 | `services/verticals/legal/matters/court_records/__init__.py` | Import freshness and provider refresh orchestration belong here. |
| Problem 2 | `services/verticals/legal/providers/ecourts_india/__init__.py` | Trusted UI facts must be promoted deliberately from real provider patterns. |
| Problem 3 | `services/verticals/legal/sync/__init__.py` and `services/verticals/legal/providers/ecourts_india/__init__.py` | Raw-source diffing is split between canonical provider views and sync materiality. |
| Problem 4 | `services/verticals/legal/matters/source_context/__init__.py` | Brief-source status belongs to source fingerprints and classifiers, not Angular. |
| Problem 5 | `services/verticals/legal/matters/summary/__init__.py` and `services/verticals/legal/matters/summary/intelligence_packet/__init__.py` | AI brief refresh is user-triggered, delta-aware, and based on curated source packets. |
| Problem 6 | `services/verticals/legal/intelligence/__init__.py`, `services/verticals/legal/intelligence/rules/__init__.py`, `services/verticals/legal/intelligence/judges/__init__.py`, and `services/verticals/legal/matters/summary/schema_recovery/__init__.py` | Post-summary QA is observe-first; recoverable schema shape is repaired without turning repair into legal analysis. |
| Problem 6.5 | `services/ask_ai/record_context.py`, `services/ask_ai/session_scope.py`, `services/verticals/legal/matters/lifecycle/scope.py`, and CE `context_engine/memory/record_context/` | Ask AI can answer from a selected matter or record without UI-authored filters, duplicate prompt context, or cross-record memory leakage. |
| Problem 7 | `scripts/legal/export_legal_raw_payload_corpus.py`, `scripts/legal/cleanup_legal_vertical_test_data.py`, and `ominsights-docs/verticals/legal/LEGAL_MONGO_STATE_AND_CORPUS_POLICY_2026_05_30.md` | Legal Mongo state is optimized by ownership and retention; raw provider payloads are preserved before destructive pre-prod cleanup. |
| Problem 7.1 | `repositories/verticals/legal/matters/timeline/timeline_repository.py`, `services/verticals/legal/matters/ai_extraction/candidates.py`, and `services/verticals/legal/readiness/assembly.py` | Permanent Legal rows store lawyer/product state; raw path/excerpt proof stays in snapshot `source_index`, and duplicate generated metadata is compacted. |
| Problem 9 | `services/verticals/legal/matters/representation/__init__.py`, import confirm models, and UI `import-representation-selector` | Court party arrays are provider truth; `representation_context` is lawyer/workspace truth and is validated by BS before import persistence. |
| Problem 9.1 | `services/verticals/legal/matters/trust_notices/__init__.py` and UI `src/app/verticals/legal/utils/legal-user-notices.ts` | Internal diagnostics are preserved for support but mapped or dropped before they become lawyer-facing warnings, failures, or preparation copy. |

## Problem 9.1: Diagnostic Copy Boundary

Internal diagnostic state is useful, but it is not product trust copy. A lawyer
can act on "latest update could not be included" or "order text is not ready."
They cannot act on "malformed AI response," "Invalid JSON in CE response," or
"File Processing marks them processed."

Rules:

- Repository rows and metadata may retain raw `failure_reason`,
  `degraded_reason`, schema recovery metadata, CE/MCP/tool details, and parser
  diagnostics for production support.
- Business Service display DTOs must expose only allowlisted
  outcome-oriented notices for lawyer-facing surfaces.
- Angular must keep a final allowlist and must not fall back to raw
  `message`, `detail`, `code`, `failure_reason`, or `degraded_reason` fields.
- Schema recovery improves availability and is not shown unless source/content
  fidelity is actually uncertain.
- Real source/material warnings remain visible: source changed, material not
  searchable, provider/court data unavailable, order text not ready, and brief
  update failed.
- Unknown future warnings stay internal until deliberately mapped with a test.

Monthly support review:

1. Aggregate unmapped Legal warning/error codes and failure reasons from logs.
2. Classify each as user-actionable, internal diagnostic, or product bug.
3. Add a public notice mapping only when the lawyer can understand and act on it.
4. Keep schema, CE/MCP, File Processing, parser, and retry mechanics out of UI
   copy unless the outcome affects source completeness.

## Production Support Breadcrumbs

When a lawyer reports that Legal readiness missed something or felt noisy, do
not start by changing prompts. Inspect the source-backed packet first:

1. Find the latest `vertical_legal_readiness_packets` row for the matter.
2. Check `warnings`, `staleness_warnings`, `source_coverage`, `source_list`,
   and section provenance.
3. Find the matching structured log event with
   `operation=readiness_packet_created` and the `packet_id`.
4. Use the log counts to confirm whether the packet had court source state
   hints, source snapshot metadata, linked documents, obligations, change
   signals, missing order PDFs, or a latest-hearing source gap.
5. If the source evidence exists but the rule missed it, add a narrow
   deterministic readiness rule with a corpus or fixture. If the source evidence
   does not exist, improve the provider normalizer, source view, source ledger,
   document-processing callback, or Ask AI record-context packet instead.

The readiness log deliberately records field names and counts, not raw court
text, notes, document text, or lawyer-entered descriptions. The packet remains
the audit artifact; the log is the support breadcrumb for live diagnosis.

## End-To-End Flow

### Problem 1: Progressive Fresh CNR Import

What changed:

- Import preview starts a provider refresh.
- Search data can show a non-saveable candidate while refresh runs.
- Only refreshed Case Detail can create a saveable import preview.
- Confirm import rejects snapshots that are not refreshed Case Detail.

Value:

- Lawyers do not import from stale cached Case Detail.
- The first matter impression is based on a fresh provider check.
- UI stays responsive without weakening import trust.

Remaining risks:

- Provider refresh can still return stale provider-side data if the provider scrape itself is lagging.
- Refresh can timeout, rate-limit, run out of credits, or return partial data.
- Provider payload block shape can change.

What corpus can improve:

- Detect repeated stale-looking refresh patterns by court, status, and payload timestamp.
- Detect new main payload blocks or missing `courtCaseData` sidecars.
- Measure timeout, 429, and partial-refresh rates.

What corpus cannot solve alone:

- Provider rate limits.
- Provider scrape lag.
- Refresh job orchestration.
- Court record freshness beyond what the provider exposes.

Where future changes go:

- Import workflow: `services/verticals/legal/matters/court_records/`
- Provider adapter or refresh/status orchestration: Legal provider adapter and Legal-owned refresh queue/status workflow
- Do not reintroduce cache-first import.

## Problem 2: Trusted Normalization

What changed:

- UI and matter persistence use a lean `court_record_facts` contract.
- Raw payload is retained, but raw fields are not broadly guessed into UI facts.
- Unproven provider fields stay null or become source-linked AI evidence.
- Dates, especially `next_date`, are gated by lifecycle and date semantics.

Value:

- UI shows fewer wrong facts.
- Missing data is treated as honest absence, not a product failure.
- Raw evidence remains available for future learning and AI-supporting context.

Remaining risks:

- Current confidence is based on provider docs, code review, and the existing roughly 280-snapshot corpus.
- Unseen court families, rare tribunals, criminal-specific payloads, consumer/forum-like payloads, and unusual High Court sidecars may produce sparse facts.
- Lawyers may perceive sparse UI as "the product does not understand my court."

What corpus can improve:

- Promote stable explicit raw paths into `court_record_facts`.
- Add tribunal or court-family sidecar fallbacks when repeated and safe.
- Improve court/date/status label handling from repeated enum and payload patterns.
- Identify high-null fields by court code, case type, status, and provider block shape.

What corpus cannot solve alone:

- Provider missing data.
- Ambiguous legal shorthand where court staff entries are inconsistent.
- Legal meaning of a field without enough source context.

Where future changes go:

- Trusted facts: `services/verticals/legal/providers/ecourts_india/court_record_facts.py`
- Date gates: `services/verticals/legal/providers/ecourts_india/date_policy.py`
- Raw block access and targeted fallbacks: `services/verticals/legal/providers/ecourts_india/payload_view.py`
- AI-only evidence families: `services/verticals/legal/providers/ecourts_india/evidence.py`
- Source provenance: `services/verticals/legal/providers/ecourts_india/source_index.py`
- Tests: `tests/verticals/legal/test_ecourts_court_record_facts.py` and provider-normalization tests

## Problem 3: Raw-Source Diffing

What changed:

- Check-for-updates diffs canonical raw-source views instead of normalized payload vs stored matter.
- Source views use stable identity keys for court facts, hearings, orders, applications, process-like records, registry records, connected matters, and other modeled families.
- Unknown complex raw shapes become QA pattern candidates instead of user-facing court-change signals.
- Matter fields still update only from trusted fresh `court_record_facts`.

Value:

- Change detection is based on source-level provider changes, not normalization artifacts.
- Normalizer changes do not produce false court-change signals by themselves.
- Lawyers get fewer noisy deltas.

Remaining risks:

- An unmapped raw family can hide a meaningful court change until pattern review promotes it.
- Weak identity keys can over-signal new records or under-signal changed records.
- Removal policy intentionally treats disappearing records conservatively, because provider omissions are common. That can hide rare real corrections.
- Materiality rules may classify a subtle legal change as quiet.

What corpus can improve:

- Discover unmapped repeated raw families from QA candidate deltas.
- Improve stable identity keys.
- Measure false positives from duplicate or reordered provider records.
- Refine materiality classification by change family.

What corpus cannot solve alone:

- Whether every source change is legally material to a specific strategy.
- Provider omissions that cannot be distinguished from real removals without a stronger provider event model.

Where future changes go:

- Canonical source view: `services/verticals/legal/providers/ecourts_india/source_view.py`
- Source-view constants: `services/verticals/legal/providers/ecourts_india/source_view_rules.py`
- Source diff policy: `services/verticals/legal/sync/source_diff.py`
- Refresh summary: `services/verticals/legal/sync/refresh_summary.py`
- Sync matter update policy: Legal sync/diffing modules
- Tests: `tests/verticals/legal/test_ecourts_source_diff.py`

## Problem 4: Meaningful Source Ledger

What changed:

- The AI brief source ledger now tracks meaningful evidence changes, not every metadata hash change.
- Supported v1 source types are court snapshots, uploaded documents, lawyer notes, and hearing outcomes.
- Document title-only churn is quiet.
- Document processing completion can mark evidence as newly useful.
- Hearing outcomes are source events.
- Change-signal review is not a source event.

Value:

- The brief refresh status is closer to "the brief may now tell a stale or incomplete story."
- Lawyers are less likely to see refresh anxiety from minor metadata churn.
- The source ledger is deterministic and Business Service owned.

Remaining risks:

- Future workflows may create brief-relevant sources that are not modeled yet, such as emails, client instructions, WhatsApp evidence, scanned-order OCR upgrades, manual issue packs, or external research packs.
- Note materiality is intentionally simple: whitespace and case-only edits are quiet, other edits are refresh-relevant.
- Reconciliation recollects active sources on source actions. This is fine for v1, but heavy matters may need optimization later.

What corpus and usage data can improve:

- Identify false-positive source refreshes lawyers ignore.
- Identify refreshes that produced no meaningful brief change.
- Identify support complaints where brief status stayed clean but the brief was stale.
- Add deterministic fingerprint normalization for repeated false-positive patterns.

What corpus cannot solve alone:

- New product workflows need explicit source-type design.
- Strategic importance of a source may depend on lawyer judgment.

Where future changes go:

- Fingerprints: `services/verticals/legal/matters/source_context/fingerprint.py`
- Collection: `services/verticals/legal/matters/source_context/collector.py`
- Classification: `services/verticals/legal/matters/source_context/delta_classifier.py`
- Headline copy: `services/verticals/legal/matters/source_context/headline.py`
- Source refs: `services/verticals/legal/matters/source_context/source_ref_resolver.py`
- User-action source recording: `services/verticals/legal/matters/lifecycle/source_recording.py`

## Problem 5: User-Triggered Delta-Aware AI Brief

What changed:

- Initial import can generate the first intelligence brief.
- Later brief refreshes are user-triggered.
- Court refresh does not automatically spend LLM tokens.
- Refresh sends previous summary, source delta, current curated packet, and research policy.
- Normal refresh reuses existing research.
- Refresh with research is explicit or strongly recommended and confirmed.
- The MCP tool returns a complete updated brief, not fragile patch operations.

Value:

- Lawyers control when AI spend and analysis refresh happen.
- Stable brief sections should remain stable.
- The source ledger tells the lawyer when a refresh is available, instead of silently rewriting the brief.

Remaining risks:

- LLM may still rewrite stable sections for style.
- LLM may overreact to a small source delta or underreact to a major source delta.
- `brief_change_summary` may be incomplete or weak.
- Production quality depends on the MCP tool seed being deployed to the live tool catalog, not only merged in git.

What corpus and evals can improve:

- Build golden evals from real matters:
  - previous summary
  - source delta
  - current curated packet
  - expected changed sections
  - expected preserved sections
- Tune the MCP prompt, output schema, and packet evidence selection against drift cases.
- Track update-scope mismatch: source delta was small but changed_sections is large, or source delta was major but update_scope is none.

What corpus cannot solve alone:

- LLM judgment risk.
- Model regressions after provider/model changes.
- Bad prompts that ignore mode or research policy.

Where future changes go:

- BS handoff query and metadata: `services/verticals/legal/matters/summary/ce/request.py`
- Packet shaping: `services/verticals/legal/matters/summary/intelligence_packet/`
- Summary request and idempotency: `services/verticals/legal/matters/summary/request/`
- Worker validation and persistence: `services/verticals/legal/matters/summary/worker/`
- MCP tool seed: `om-insights-mcp-servers/scripts/tool_catalog/tools/09_legal_case_intelligence_brief.json`
- CE structured extraction path only if active-tool execution or artifact admission is broken

## Problem 6: Observe-First Intelligence QA

What changed:

- Deterministic Legal intelligence evaluation no longer blocks summary persistence.
- Rule definitions are runtime policy in Mongo, with conservative YAML bootstrap defaults.
- The interpreter supports fixed templates only; Mongo cannot execute arbitrary logic.
- Recoverable malformed CE summary shape can be repaired through a fixed ladder: one retry, deterministic envelope repair, then one minimal-context schema repair call when useful content exists.
- MCP `legal_case_intelligence_faithfulness_judge` reviews completed briefs against the same curated packet asynchronously after persistence.
- MCP `legal_case_intelligence_schema_repair` reshapes malformed JSON only; it receives no court facts, source context, previous summary, or raw provider data.
- Deterministic findings, judge findings, source coverage, and candidate rules are stored in `vertical_legal_intelligence_observations`.
- Judge job state is stored in `vertical_legal_intelligence_judge_jobs`.
- High-severity deterministic product-safety findings can add warnings, but summaries still persist unless CE/transport failed or schema remains unrecoverable.

Value:

- Lawyers are not blocked by brittle keyword checks.
- Useful malformed AI output is recovered instead of producing a failed brief when the legal content is already present.
- BS still gets structured QA evidence about unsupported specificity, unsafe date/status language, invented authority strength, missing source refs, and manual-verification assurance phrases.
- Production learning is reviewable and data-driven instead of silently changing prompts or trusted facts.

Remaining risks:

- The judge can produce false positives or miss drift.
- Observations can become dead telemetry if nobody reviews them.
- Deterministic rules can become fake law if promoted too broadly.
- Schema recovery can hide repeated prompt/schema weakness if metrics are ignored.
- Extra judge calls add cost, so async dedupe and stale-job skipping must stay working.

What corpus and observations can improve:

- Repeated unsupported IA/statute/disposal claim patterns.
- Better source packet coverage where CE lacks evidence.
- Better deterministic templates for narrow, source-checkable drift.
- Prompt/schema tuning for the judge tool.
- Prompt/schema tuning for the brief and schema repair tools when recovery rates rise.
- Rule demotion when repeated false positives appear.

What corpus cannot solve alone:

- True legal merits.
- Whether an authority is binding in a nuanced jurisdictional sense.
- Whether the lawyer's strategy should treat a source as material.
- Whether an external research provider returned complete legal authority.

Where future changes go:

- Intelligence facade: `services/verticals/legal/intelligence/service.py`
- Rule interpreter and registry: `services/verticals/legal/intelligence/rules/`
- Observation writer and candidate generator: `services/verticals/legal/intelligence/observations/`
- Judge CE payload/parser: `services/verticals/legal/intelligence/judges/`
- Judge job repository: `repositories/verticals/legal/intelligence/legal_intelligence_judge_job_repository.py`
- Schema recovery: `services/verticals/legal/matters/summary/schema_recovery/`
- Summary worker observer hook: `services/verticals/legal/matters/summary/worker/legal_intelligence_observer.py`
- Async judge dispatch: `services/verticals/legal/matters/summary/worker/judge_dispatch.py`
- MCP judge tool seed: `om-insights-mcp-servers/scripts/tool_catalog/tools/10_legal_case_intelligence_faithfulness_judge.json`
- MCP schema repair tool seed: `om-insights-mcp-servers/scripts/tool_catalog/tools/11_legal_case_intelligence_schema_repair.json`

## Problem 6.5: Matter-Scoped Ask AI Selected-Record Memory

What changed:

- UI sends only typed `selected_context.record`, `selected_context.documents`, `selected_context.knowledge`, and `selected_tools`.
- Business Service owns session `active_context`, `scope_revision`, record validation, document validation, and CE request shaping.
- Business Service builds a bounded generic `record_context` packet for selected records.
- Legal matter scope contributes current matter details, recent timeline, verified directions, linked document availability, and the latest completed intelligence brief as a derived `record_summary` block when available.
- Business Service computes `record_context_hash` from prompt-visible source blocks and selected document ids.
- Context Engine stores the exact BS-provided selected-record packet in a separate hot `record_context_memory` store for same-session follow-ups.
- Context Engine hydrates hot selected-record memory only when business, user, session, record identity, hash, and version all match.
- Context Engine keeps selected-record memory separate from normal conversation memory and PostLLM checkpoints.
- Prompt assembly exposes exactly one effective record context as budgeted `REFERENCE MATERIALS`.
- Response-cache signatures include record identity, `record_context_hash`, and version so cached answers cannot cross records or stale packets.

Value:

- A lawyer can open Ask AI from a matter and ask "who is respondent 2?", "what happened at the last hearing?", or "what directions are pending?" without relying only on document retrieval.
- Ordinary follow-ups avoid repeated BS timeline/obligation/document queries.
- Freshness-sensitive questions such as "latest", "next date", "status", "what changed", or Indian date-language variants rebuild from BS instead of trusting a stale hot packet.
- The UI remains thin and vertical-neutral. CE remains vertical-agnostic. MCP still receives only executable document scope and does not infer records.

Remaining risks:

- The freshness marker list is deterministic and can miss user wording. Misses are mitigated by a short BS reuse window and record-context invalidation when CE cannot hydrate.
- The Legal record packet is bounded, so long matters may omit older events. That is intentional for v1, but support complaints should drive packet selection improvements.
- The latest intelligence brief is derived orientation. If it conflicts with current source blocks, current matter facts/events/actions should win.
- Redis loss causes a safe rebuild path, not data loss, but the second-turn latency can increase.

Where future changes go:

- Browser contract and active context display: `om-insights-ui/src/app/features/owner/owner-chat/` and `src/app/core/models/tool.model.ts`
- BS selected-context mutation and CE payload shaping: `services/ask_ai/session_scope.py`
- BS generic record packet hashing and source-block contract: `services/ask_ai/record_context.py`
- BS record resolution: `services/ask_ai/record_scope.py` and `services/verticals/dispatch/record_scope.py`
- Legal matter packet source blocks: `services/verticals/legal/matters/lifecycle/scope.py`
- CE hot selected-record memory: `context_engine/memory/record_context/` and `context_engine/pipeline/steps/pre_llm/record_context_memory.py`
- CE prompt and cache boundaries: `context_engine/fusion/prompt/`, `context_engine/scope/record_context.py`, and `context_engine/cache/core/request_execution_signature.py`

## Problem 9: Court Facts Are Not Representation Facts

What changed:

- Import confirm no longer accepts only `client_role`.
- Ready import previews expose exact `party_selection_options` from checked `court_record_facts.petitioners` and `court_record_facts.respondents`.
- The lawyer must select one, multiple, or all court-listed parties on one side before save.
- Business Service validates selected party refs against the retained import snapshot and builds `representation_context`.
- `representation_context` stores only represented parties. Opponent display is derived from `court_record_facts`, so the model does not duplicate every party on the other side.
- Imported `client_name`, `client_role`, and `opponent_name` are display projections from `representation_context`, not browser-authored truth.
- Import UI is side-first: select petitioner/respondent side, use an all-on-side shortcut for the common case, and expand long party lists only when needed.
- Provider refresh reconciliation never silently remaps representation. If selected indexes disappear or exact party names change, representation moves to `needs_review`.
- Matter intelligence packets, source-context packets, readiness context, obligation extraction context, and Ask AI record context now receive `representation_context`.
- Brief source hashes and source manifests include the representation lens separately from court snapshot facts. A representation change can make a brief stale even when the eCourts payload itself did not change.
- MCP Legal tools are prompted to use `representation_context` when present and treat `client_role` as fallback only.

Value:

- A lawyer importing a matter as respondent 2 no longer gets AI, tasks, or display labels written as if the first petitioner were the client.
- Multi-party Indian litigation is treated as normal, not an edge case.
- Court truth and workspace truth stay separate: provider parties remain source facts; representation is a lawyer/workspace declaration.

Remaining risks:

- V1 supports representation on one side only. Cross-side representation, monitoring-only matters, and party-not-listed workflows need a future explicit UX.
- Party indexes are stable enough for current corpus-backed eCourts arrays, but provider refresh can reorder or correct names. The mitigation is `needs_review`, not auto-remap.
- Obligation relevance remains text-based. Exact side+ordinal/name matching improves safety, but ambiguous generic phrases such as "respondents" stay `unknown` when only some respondents are represented.

Where future changes go:

- Import preview and confirm contract: `models/verticals/legal/imports.py` and `services/verticals/legal/matters/court_records/`
- Representation validation/display/reconciliation: `services/verticals/legal/matters/representation/`
- UI selection: `om-insights-ui/src/app/verticals/legal/components/import-representation-selector/`
- AI packet lensing: source-context, summary/intelligence packet, readiness context, and Ask AI Legal record scope builders
- Do not put representation inference in Angular, CE, or MCP Python.

## Corpus Reinforcement Framework

Run this loop once the product has enough real CNRs, starting at 1,000 matters and repeating at 5,000 and 10,000.

### 1. Collect Signals

Collect:

- Raw snapshot payload hashes and provider timestamps.
- `court_record_facts` null rates by field.
- QA pattern candidate source deltas.
- Refresh timeout, rate-limit, not-found, and partial-refresh rates.
- User-visible change signal counts and dismissed/ignored rates.
- Brief refresh status transitions.
- Brief refresh requests with no meaningful output change.
- Support complaints where UI or brief looked stale or sparse.

Group by:

- provider
- court code
- court name
- case type
- status
- tribunal/high-court/district family
- payload block shape
- source family

### 2. Classify Each Pattern

Use this decision table:

| Pattern | Product risk | Owner |
|---|---|---|
| Repeated null UI fact but stable raw field exists | Sparse UI | `court_record_facts.py` |
| Date-like field is present but misleading | Wrong UI/listing risk | `date_policy.py` |
| New repeated sidecar block | Missing facts/evidence | `payload_view.py`, `evidence.py`, `source_view.py` |
| Repeated QA candidate delta | Missed change signal | `source_view.py`, `source_diff.py` |
| Reordered duplicate records create false deltas | Anxiety/noise | source-view identity key |
| Title/status metadata causes source refresh | Anxiety/noise | source-context fingerprint |
| Lawyer refreshes brief but output does not change | False-positive brief status | source ledger classifier or prompt eval |
| Brief changes stable sections without source reason | AI drift | MCP prompt and golden eval |
| Provider refresh often pending/rate-limited | Freshness gap | provider refresh orchestration |

### 3. Promote Only Proven Rules

Before changing code, require:

- Positive examples across multiple matters or one strong court-family cluster.
- At least one counterexample showing why broad aliasing would be unsafe.
- A clear failure mode if the rule is wrong.
- A test that proves both the promotion and the counterexample.

### 4. Do Not Use AI As A Substitute For Source Rules

Do not solve unknown payload shape by passing raw JSON to CE.

Preferred order:

1. Add deterministic source-view family or identity rule.
2. Add curated AI evidence family with source refs.
3. Promote to `court_record_facts` only if it is safe for UI/matter truth.
4. Add prompt guidance only after the data contract is explicit.

### 5. What Future Corpus Can And Cannot Solve

Corpus can solve or reduce:

- New field discovery.
- Stable sidecar detection.
- Date gate tuning.
- Court-family fallbacks.
- Source-view identity stability.
- Source diff materiality tuning.
- Source-ledger false positives.
- AI brief drift evals and prompt tuning.

Corpus cannot solve by itself:

- Provider outages.
- Provider scrape lag.
- Court data missing at source.
- Provider credits/rate limits.
- Whether a legally ambiguous fact matters to one lawyer's strategy.
- LLM model regressions without an eval harness.

## Current Comfort Level

The architecture is solid for v1 because each layer fails conservatively:

- Import waits for refreshed Case Detail.
- UI shows trusted facts or nothing.
- Source diff detects known source changes and quarantines unknown families for QA.
- Source ledger marks meaningful brief-refresh status rather than every hash change.
- AI refresh is user-triggered and anchored to previous summary plus source delta.

The product is not "done forever." The deliberate next improvement loop is production corpus analysis plus golden AI brief evals.
