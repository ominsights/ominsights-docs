# Legal Provider Normalization Contract And Quality Matrix

Version: 0.5
Last updated: 2026-05-17
Status: Current contract plus Business Service normalization, source-preservation, and refresh-into-Case-Detail checkpoints
Audience: OmInsights Legal product, Business Service engineers, UI engineers, QA
Primary implementation repo: `om-insights-business-service`
Primary implementation area: `adapters/verticals/legal`, `models/verticals/legal`, `services/verticals/legal`

## How To Use This Document

Use this document to approve the next Legal provider-normalization implementation pass.

This is not a migration plan for historical customer data. OmInsights Legal is still pre-production for this contract, so the correct approach is to enhance the existing normalization contract directly, not create a separate v2 compatibility layer.

After approval:

1. Business Service models and the eCourtsIndia adapter should be updated to match this contract.
2. The data-quality matrix should become fixture-backed unit tests.
3. Any implementation rule that must guide future agents should be promoted into `.ai-playbooks/bs-vertical-depth-lld.md` or `.ai-playbooks/bs-playbook.md` with a changelog entry.

## Executive Summary

The current normalized Legal import contract captures the main matter, timeline, and orders, but it leaves out high-value legal-operational evidence already present in provider raw payloads:

- Interlocutory applications.
- Processes such as summons, warrants, and notices.
- Linked, tagged, transferred, and earlier-court matters.
- FIR/criminal context.
- Caveats.
- Case category and enum display labels.
- Cause-list evidence.
- Legal provisions with raw Act/section/rule/article text.
- Alternate identifiers such as diary/internal/old/transferred case numbers.
- Appearance, absence, ex parte, adjournment/no-progress, and lower-court-record hints in timeline rows.
- Monetary direction hints such as costs, deposit, security, compensation, court fee, and interim compensation.
- Provider transport/error state separated from court truth.
- Provider freshness and count-consistency diagnostics.

These are not optional decoration. For Indian litigators, they decide whether a matter is ready, risky, blocked, urgent, stale, or misleading.

The target contract should be an applicability-aware legal source graph:

```text
Raw provider JSON
  -> deterministic provider normalizer
  -> normalized legal evidence graph
  -> quality diagnostics and trust labels
  -> business-owned matter/timeline/order/readiness state
```

The normalizer must not assume every field applies to every case. A missing FIR in a civil suit is fine. A missing FIR in an FIR-based criminal matter is a trust warning. A missing next date in a disposed matter is fine. A missing next date in an active pending matter is a trust warning. The quality layer must encode that difference.

## Table Of Contents

- [Product Principle](#product-principle)
- [Evidence Gate And Non-Invention Standard](#evidence-gate-and-non-invention-standard)
- [Scope](#scope)
- [Source Research Summary](#source-research-summary)
- [Second-Pass Findings](#second-pass-findings)
- [Current Business Service Implementation Checkpoint](#current-business-service-implementation-checkpoint)
- [Original Normalization Gap Baseline](#original-normalization-gap-baseline)
- [Normalization Target](#normalization-target)
- [Source Precedence](#source-precedence)
- [Universal Evidence Envelope](#universal-evidence-envelope)
- [Core Normalized Families](#core-normalized-families)
- [Archetype Classifier](#archetype-classifier)
- [Quality Matrix](#quality-matrix)
- [Implementation Plan](#implementation-plan)
- [Test Plan](#test-plan)
- [Implementation Guardrails](#implementation-guardrails)
- [Open Review Questions](#open-review-questions)
- [Recommended Approval Scope](#recommended-approval-scope)

## Review Decisions Incorporated

The latest engineering review raised ten gaps. This document incorporates the well-engineered parts and keeps the risky parts bounded:

| Review point | Decision | Why |
| --- | --- | --- |
| Registry defects / office reports | Accept | Filing defects are real readiness blockers in High Courts and Supreme Court-style workflows. Normalize when present and warn when active matters appear blocked. |
| Compliance / steps language | Accept as signal, not extraction | Deterministically flag deadline/compliance language for prioritization, but leave exact obligation extraction to reviewed AI or lawyer confirmation. |
| Lower-court context for appeals/revisions | Accept | Appeal readiness is weak without impugned/lower-court order context. Prompt for it when missing. |
| Indian date formats | Accept | Provider and court surfaces use mixed display formats. Normalizer must parse common Indian forms and preserve raw. |
| Party role hints | Accept as suggestion only | Useful for import UX, but never authoritative without lawyer confirmation. |
| Stayed vs interim stay distinction | Accept | Case-level stay and order-level/interim relief are different legal states. |
| Vakalatnama / advocate-on-record status | Accept as readiness prompt | Important for lawyer operations, but usually not a hard provider-quality warning. |
| Limitation boundary | Accept with strict copy | Produce review prompts, never legal conclusions like "time-barred" or "expired." |
| Multi-language/transliteration handling | Accept | Preserve names exactly; no fuzzy or cross-script auto-merge. |
| Cause-list type significance | Accept | Supplementary/urgent/fresh/regular categories affect attention priority. |

## Second-Pass Findings

The second review compared this contract against the current Business Service adapter/models/tests, the eCourtsIndia API documentation, eCourts/e-Committee surfaces, Supreme Court public case-status/filing surfaces, NJDG dimensions, and High Court filing practice. The original document covered the major families. The highest-value additions are smaller trust primitives:

| Finding | Decision | Contract impact |
| --- | --- | --- |
| Legal provisions need structure, not only strings | Add | Normalize Act/section/rule/order/article fragments with raw text and source path. This is critical for criminal, NI, arbitration, tax, writ, and special-statute matters. |
| Alternate identifiers matter across forums | Add | Capture diary number, internal case number, old/new case number, filing/registration/CNR components, and forum-specific identifiers. |
| Business rows contain appearance and side text | Add | Preserve petitioner/respondent/counsel appearance text, absence/ex parte hints, and personal-appearance signals in timeline evidence. |
| Adjournment/no-progress reasons are readiness signals | Add | Normalize adjournment reason hints such as judge on leave, at request of counsel, no steps, awaiting LCR/TCR, or records not received. |
| Monetary directions are high-value but risky | Add as hints | Costs, deposits, security, compensation, court fee, and interim compensation are flagged for extraction/review, not auto-created obligations. |
| `subordinateCourt` is a raw primitive, not only `earlierCourtDetails` | Add | Treat subordinate/lower-court details and lower-court-record status as first-class appeal/readiness context. |
| Cause-list result metadata affects trust | Add | Capture listing number, internal case number, array-valued judges/case numbers, returned count, limit, offset, and available-date source metadata. |
| Provider errors can masquerade as missing legal data | Add | Keep transport, rate-limit, credit, account, and validation errors separate from court-status facts. |
| Court abbreviations are useful but dangerous | Bound | Preserve raw shorthand like `FP`, `CN`, `CE`, `arg`, `await LCR`; only expand via a reviewed glossary. |
| More archetypes can become over-engineering | Bound | Add a few high-frequency/domain-critical archetypes, but prefer secondary tags over one schema per statute. |

## Current Business Service Implementation Checkpoint

The first Business Service normalization and preserve-sources passes are implemented under `om-insights-business-service/services/verticals/legal/providers/ecourts_india/`. This checkpoint is deterministic and source-preserving enough for preview, confirm, sync snapshots, source inspection, quality diagnostics, and later AI/lawyer-review workflows.

### Implemented Shape

| File | Responsibility |
| --- | --- |
| `provider.py` | Provider-facing service facade. Delegates case-detail interpretation to `EcourtsIndiaCaseNormalizer`. Treats Refresh ack as transport state and normalizes only Case Detail. |
| `normalizer.py` | Orchestrates case-detail normalization into matter, timeline, orders, evidence families, quality diagnostics, warnings, and snapshot payloads. It has no HTTP client, queue logic, UI logic, or CE/LLM calls. |
| `timeline.py` | Merges `businessOnDateEntries`, `historyOfCaseHearings`, and order dates into normalized timeline events with stable source refs and order links. |
| `orders.py` | Merges and deduplicates interim orders, judgment orders, and `files.files` records. |
| `evidence.py` | Assembles the normalized evidence families and core identity/court/party/provision evidence. |
| `evidence_records.py` | Normalizes raw record families: interlocutory applications, processes, notices, filed documents, registry defects, FIR/criminal context, linked/tagged matters, lower-court context, caveats, cause-list entries, provider AI, and provider transport metadata. |
| `evidence_hints.py` | Emits review-priority hints from timeline/provider text. These hints are not obligations and are marked `hint_only_needs_review`. |
| `evidence_shared.py` | Owns the shared evidence envelope and `NORMALIZED_EVIDENCE_KEYS` used by import confirm and sync refresh snapshots. |
| `source_index.py` | Builds the compact source index embedded in existing court-import snapshots. It records raw paths, bounded excerpts, snapshot/request metadata, freshness, trust state, and retention metadata without creating a new collection. |
| `quality.py` | Emits applicability-aware diagnostics, source coverage, date parse checks, durable identity checks, and count-consistency checks. |

### Current Normalizer Mental Model

```text
Raw eCourts payload
  -> extract courtCaseData plus sidecars such as entityInfo/files/descriptions/provider AI
  -> matter draft: identity, court, status/stage, parties, dates, counts
  -> timeline draft: hearing/business/order events with source refs
  -> order draft: interim/judgment/file records deduped by stable identity
  -> evidence families: source-linked legal-operational facts and hints
  -> source_index: raw path/excerpt/request/snapshot proof for each source_ref
  -> quality diagnostics: missing core fields, date conflicts, count mismatches
  -> snapshot: raw payload when retained plus normalized payload for preview/confirm/sync
```

For refresh flows:

```text
Provider Refresh ack
  -> store only as transport/pending evidence when Case Detail is not ready
  -> poll/fetch Case Detail
  -> normalize refreshed Case Detail
  -> diff/import from Case Detail, never from the ack alone
```

### Implemented Evidence Families

| Family | Purpose | Trust rule |
| --- | --- | --- |
| `court_context` | Court, code, district/state, bench, section, judge metadata. | Provider evidence, needs review. Enum labels are only from provider `descriptions.enumLookup`. |
| `alternate_identifiers` | Filing, registration, internal, old/transferred, CNR component identifiers. | Provider evidence, needs review. |
| `legal_provisions` | Raw Act/section/rule/article text and coarse family labels. | Raw text preserved; labels are classification hints, not advice. |
| `parties` | Petitioner/respondent sides with advocate text when present. | Preserve provider spelling/transliteration exactly. No fuzzy merging. |
| `applications` | IA/application records with number, filing date, status, remarks, and coarse classification. | Provider evidence, needs review. |
| `process_events` | Summons/notices/warrants/process events and service outcome hints. | Provider evidence, needs review. |
| `notices`, `filed_documents`, `registry_defects`, `caveats` | Raw court/registry records when provider supplies them. | Optional absence does not warn. Presence is preserved. |
| `criminal_context` | FIR/criminal raw block when provider supplies it. | Optional absence does not warn unless a later approved rule proves applicability. |
| `connected_matters`, `lower_court_context` | Linked/tagged/transferred/lower-court records. | Provider evidence, needs review. |
| `cause_list_entries` | Listing entries when present in case-detail style payloads. | Listing evidence, not proof of current live cause list freshness. |
| `provider_analysis` | Provider AI blocks from case or order files. | Always `provider_ai_needs_review`. |
| `provider_transport` | Provider request/status/error/meta separate from court truth. | Transport evidence, never court status. |
| `procedural_signals`, `monetary_direction_hints` | Regex-detected review hints such as reply/service/compliance/costs/deposit language. | `hint_only_needs_review`; never action ledger items or legal conclusions. |
| `quality` | Coverage, warnings, parse/count/durable identity checks, and archetype tags. | Diagnostic only; no legal advice. |
| `source_index` | Compact proof map keyed by `source_ref`, including raw path, raw excerpt, snapshot/request metadata, provider freshness, trust state, and retention metadata. | Embedded in existing `vertical_legal_court_snapshots` snapshots; no separate collection in this phase. |

### Deliberate Non-Goals In This Checkpoint

- No CE/LLM calls.
- No automatic legal obligations.
- No due-date extraction from regex.
- No limitation conclusions.
- No party-role assignment without lawyer confirmation.
- No warning just because optional provider families are empty.
- No historical customer-data migration or compatibility layer.

### Verification Evidence

The current implementation is backed by `tests/verticals/legal/test_provider_normalization.py`, including:

- source-linked evidence family normalization.
- optional evidence absence not creating false warnings.
- provider count mismatches producing quality warnings without fake obligations.
- court status/stage separation.
- disposed matter next-date handling.
- provider refresh acknowledgement preservation.
- order/timeline source linking and deduplication.

Latest local verification for this checkpoint:

```text
python3 -m ruff check <touched normalizer/import/sync/test files> -> passed
python3 -m pytest tests/verticals/legal/test_provider_normalization.py tests/verticals/legal/test_import_service.py -q -> 175 passed
python3 -m pytest tests/verticals/legal -q -> 230 passed
make verify -> app loaded, 138 routes
```

### Preserve-Sources Checkpoint

The preserve-sources pass uses the existing `vertical_legal_court_snapshots` collection. It does not add a new collection.

Current storage shape:

```text
vertical_legal_court_snapshots
  raw_payload              retained under existing snapshot retention
  normalized_payload
    matter
    timeline_events
    orders
    evidence families
    source_index           compact durable proof map
  source_index             same compact proof map for direct snapshot inspection
```

Each `source_index` entry is keyed by the same `source_ref` used by normalized records. Entries include the provider, request kind, provider request id, raw JSON path, raw paths, raw keys, bounded raw value excerpt, checked time, provider modified time when available, trust state, snapshot id, retained-until timestamp, and whether raw payload was retained.

Why embed now:

- Source refs are read with the import snapshot and normalized payload.
- A separate collection would add repository/index/retention complexity before access patterns prove it is needed.
- MongoDB document modeling favors embedding related data when it is commonly read together and bounded.
- Future extraction remains possible if source graphs become large, need independent retention, or require cross-matter querying.

### Refresh-Into-Case-Detail Checkpoint

The refresh trust pass is implemented in Business Service for eCourtsIndia:

- Import preview uses `refresh_case_detail()` when the provider supports it.
- `refresh_case_detail()` calls provider Refresh, then fetches Case Detail after the provider ack.
- A successful preview snapshot is importable only from normalized Case Detail.
- If Refresh is accepted but Case Detail is not ready, Business Service stores a refresh-request snapshot and returns `refresh_requested` / `not_found_after_refresh` instead of creating a stale matter preview.
- Existing matter sync uses the same status-returning refresh path. `Sync eCourts` now means Refresh -> Case Detail -> normalize -> diff. A pending provider scrape records `sync_status=refresh_requested` or `not_found_after_refresh`; it is not reported as `no_changes`.
- Provider `dateModified` remains display/debug evidence only. It is not used to skip refresh for active legal trust paths.

### Remaining Before Source-Backed Obligations

The next section is not more source storage or refresh plumbing. The next section is cleaning the obligation path: remove legacy deterministic "review imported order" candidates, then let async AI propose obligations only after matter import and only when each proposal cites source refs from `source_index`, uploaded order documents, or lawyer-confirmed evidence.

## Product Principle

Provider data is evidence, not truth.

The court/provider record should be preserved with provenance, normalized into stable legal concepts, and shown with explicit trust state. Lawyer-owned corrections and confirmations remain stronger than provider data. AI-generated summaries or provider AI analysis are never ground truth until reviewed.

## Evidence Gate And Non-Invention Standard

This contract is the source document for future normalized JSON sent to LLMs for summaries, readiness, applicable-case reasoning, and next-step suggestions. Therefore the normalizer must be stricter than a normal product mapper: it must never invent legal facts, expected fields, missing-field warnings, workflow states, or obligations from general legal intuition.

Every normalized family, field, quality check, and warning must be backed by at least one accepted evidence class:

| Evidence class | Accepted for implementation law? | Use |
| --- | --- | --- |
| Live provider raw payload field/value | Yes | Normalize the field with source ref and raw value preservation. |
| Current adapter/test fixture showing the field/value | Yes | Implement and test behavior against the fixture. |
| Official court/provider documentation showing the field/source surface | Yes | Add support, but only warn on absence when applicability is proven. |
| Lawyer-reviewed product decision | Yes | Encode as policy only after approval and test it with fixtures. |
| User-approved business rule | Yes | Add to the contract and implementation plan with changelog. |
| General Indian legal knowledge without raw/source proof | No | Keep as research note or review prompt, not a data-quality warning. |
| AI/provider AI summary without raw court corroboration | No for fact truth | Store as review-required helper evidence only. |

Implementation rules:

- Preserve raw provider values and `source_ref` before interpreting them.
- Use `provider_optional` or `unknown` when applicability is not proven.
- A missing field becomes `missing_from_provider` only when the source family is proven applicable for that court/archetype/stage by raw payload shape, official docs, fixtures, or lawyer-approved policy.
- A quality warning must state why absence/conflict matters and point to the evidence source or policy rule.
- If a rule is plausible but unverified, document it under Open Review Questions or source-only diagnostics; do not implement it as a warning.
- Do not infer legal conclusions, duties, deadlines, party fault, case merits, limitation expiry, payment liability, or next steps from regex or generic stage text.
- Downstream LLMs must receive source-linked evidence and quality labels, not assumed facts.

## Scope

In scope:

- Existing eCourtsIndia Case Detail normalization.
- Existing eCourtsIndia Case Refresh normalization.
- Existing eCourtsIndia Search normalization as discovery evidence.
- Existing eCourtsIndia Cause List normalization as listing/freshness evidence.
- Existing court import snapshot storage.
- Existing Legal import preview/confirm/readiness workflows.
- Data-quality diagnostics during normalization.
- Unit-testable fixture matrix for major Indian matter archetypes.

Out of scope for the first implementation pass:

- UI redesign for every new evidence family.
- Automatic legal advice or limitation-date legal opinions.
- Background portfolio polling.
- Paid provider Order AI as the default import path.
- Historical production migration or backfill.

## Source Research Summary

### Official Court Data Surfaces

The official eCourts Services Portal exposes case status, cause lists, daily orders, final judgments, and case search by case number, FIR number, party name, advocate name, filing number, Act, or case type.

Source: [eCourts Services Portal](https://ecommitteesci.gov.in/service/ecourts-services-portal/)

The official eCourts mobile app describes the practical lawyer-facing case record:

- Search by CNR, case number, party name, filing number, FIR number, advocate name, caveat, pre-trial, relevant Act, and case type.
- Case details: case type, filing number/date, registration number/date, and CNR.
- Case status: first hearing date, next hearing date, state/stage of case, court number, and judge.
- Expandable sections: petitioner/advocate, respondent/advocate, Acts, history of case hearing, judgment/order, and transfer details.
- My Cases, Today's Cases, refresh, and Date Case List for advocate cause-list workflow.

Sources:

- [eCourts Services Mobile App](https://ecommitteesci.gov.in/service/ecourts-services-mobile-application/)
- [eCourts Services App listing](https://apps.apple.com/in/app/ecourts-services/id1260905816)

The National Judicial Data Grid confirms that age, stage, case type, civil/criminal split, pendency, and disposal are important judicial data dimensions.

Sources:

- [NJDG, Department of Justice](https://doj.gov.in/the-national-judicial-data-grid-njdg/)
- [NJDG, e-Committee](https://ecommitteesci.gov.in/service/national-judicial-data-grid/)

Supreme Court public surfaces show additional forum-specific identifiers and filings that the normalizer should preserve when provider payloads include them: Diary Number, Case Number, CNR Number, AOR Code, Party Name, Court/Tribunal search, Office Reports, Caveat, Daily Orders, Interlocutory Applications, Case Category, Default List, Court Fees, and Limitation Calculator. These should not force district-court payloads into a Supreme Court shape, but they prove the contract must support diary/AOR/office-report/application metadata.

Sources:

- [Supreme Court Case Status by Diary Number](https://www.sci.gov.in/case-status-diary-no/)
- [Supreme Court Interlocutory Application Nomenclature](https://www.sci.gov.in/interlocutary-application/)

### Provider API Surfaces

The eCourtsIndia provider docs identify the following relevant surfaces:

- Case Detail by CNR: parties, advocates, judges, hearing history, orders, IAs, tagged matters, and more.
- Case Search: full-text search with filters for party, advocate, judge, court, case type, dates, status, category, and facets.
- Case Refresh: async queue, then fetch Case Detail after completion.
- Cause List Search: entries by case number, date, judge, advocate, litigant, state, district, and court.
- Order endpoints: order metadata, watermarked PDFs, markdown, and AI analysis.
- Enum Reference: case status, judicial section, case type, court codes, case category, bench type, state codes, court types, and cause-list types.
- Court Structure: states, districts, complexes, courts.

Important provider gotchas:

- Search can silently return empty results for wrong enum codes.
- High Court search codes may need bench suffixes.
- NCLT codes may need trailing provider-specific suffixes.
- Cause List uses offset pagination.
- `courtNo` and `court` are distinct in cause lists.
- Dates use `YYYY-MM-DD`; datetimes may use timezone suffixes.
- Case category in case data can be free-form court text.
- Acts/Sections filter coverage can be limited.
- Full order text may already be available in Case Detail under `files[].markdownContent`.
- The Case Detail example includes `subordinateCourt`, `earlierCourtDetails`, `interlocutoryApplications`, `listingDates`, `notices`, and `caveatDetails`.
- Business-on-date rows can include side/appearance text such as `petitioner` and `respondent`, not only the proceeding note.
- Cause List results can include `listingNo`, `internalCaseNo`, array-valued `caseNumber` and `judge`, `dateCreated`, `dateModified`, `returnedCount`, `limit`, and `offset`.
- Order AI can contain statutes, case law, counsel appearance, costs, specific directions, deposits, and compliance risks; these remain provider-AI evidence, not trusted fact.
- Error codes such as invalid token, inactive account, insufficient credits, subscription required, rate limit, invalid CNR, invalid filename, or case not found are transport/provider states and must not be confused with court status.

Sources:

- [eCourtsIndia API documentation](https://ecourtsindia.com/api/docs)
- [eCourtsIndia API overview](https://ecourtsindia.com/api)

### Registry, Filing, And Cause-List Practice Anchors

High Court registry defects and objections are real operational blockers. Delhi High Court's common objection lists include defects such as missing caveat reports, proof of service, signatures/stamps, certified copies, translations, listing proformas, power of attorney/Vakalatnama, court fee, and lower-court record requirements. These are not final merits facts; they are readiness blockers that can prevent listing or progress.

Sources:

- [Delhi High Court list of common objections](https://delhihighcourt.nic.in/web/faqs/list-of-common-objections)
- [Delhi High Court common objections PDF](https://www.delhihighcourt.nic.in/files/announcements/publicnotice_eg7qn6pi.pdf)

Cause-list type is meaningful. Delhi High Court publishes ordinary, advance, supplementary, deletion-note, and pronouncement lists. Supplementary lists often represent later additions or urgent listings; advance lists are future/planning evidence, not the same as today's final board.

Sources:

- [Delhi High Court cause lists](https://www.delhihighcourt.nic.in/web/cause-lists)
- [Delhi High Court PDF cause list archive page](https://delhihighcourt.nic.in/web/cause-lists/cause-list?page=1)

### Indian Procedure Anchors

This contract must map provider data to the lifecycle of Indian litigation, not just to generic case metadata.

Core procedural anchors:

- Civil matters: institution, summons, pleadings, issues, evidence, arguments, judgment, decree, execution, appeals, transfers, injunctions/interlocutory applications.
  Source: [Code of Civil Procedure, 1908](https://www.indiacode.nic.in/handle/123456789/2191)
- Criminal matters: FIR/police report or complaint, summons/warrant, bail/remand, charge, trial, evidence, statement of accused, arguments, acquittal/conviction, appeal/revision.
  Source: [Bharatiya Nagarik Suraksha Sanhita, 2023](https://www.indiacode.nic.in/handle/123456789/21615)
- Offence sections: BNS/older IPC and special statutes determine criminal case meaning.
  Source: [Bharatiya Nyaya Sanhita, 2023](https://www.indiacode.nic.in/handle/123456789/20062)
- Evidence/document proof: documents and electronic records matter for readiness and proof surfaces.
  Source: [Bharatiya Sakshya Adhiniyam, 2023](https://www.indiacode.nic.in/handle/123456789/20063)
- Limitation: suits, appeals, and applications have limitation windows; the product can flag review prompts but must not give automatic legal advice.
  Source: [Limitation Act, 1963](https://www.indiacode.nic.in/indiacode/handle/123456789/1565?view_type=browse)

Common high-volume/specialized archetype anchors:

- NI Act cheque dishonour matters: complaint, summons, summary trial, affidavit evidence, interim compensation, compounding, appeal deposit.
  Source: [Negotiable Instruments Act, 1881](https://www.indiacode.nic.in/handle/123456789/2189)
- Arbitration matters: interim measures, appointment, challenge, award, setting aside, enforcement.
  Source: [Arbitration and Conciliation Act, 1996](https://www.indiacode.nic.in/handle/123456789/12660?view_type=browse)
- Commercial disputes: commercial courts, case-management discipline, summary judgment, strict filing/document schedules.
  Source: [Commercial Courts Act, 2015](https://www.indiacode.nic.in/handle/123456789/17489?locale=en)
- Insolvency/NCLT matters: applications, CIRP/resolution, liquidation, NCLT/NCLAT forum hierarchy.
  Source: [Insolvency and Bankruptcy Code, 2016](https://www.indiacode.nic.in/handle/123456789/2154)
- Consumer matters: complaints, district/state/national commission hierarchy, appeals.
  Source: [Consumer Protection Act, 2019](https://www.indiacode.nic.in/handle/123456789/15256)
- MACT matters: accident compensation claims, award, execution-like enforcement.
  Source: [Motor Vehicles Act, 1988](https://www.indiacode.nic.in/bitstream/123456789/9460/1/a1988-59.pdf)
- RERA matters: complaints, adjudicating officer, appellate tribunal, High Court appeal.
  Source: [Real Estate (Regulation and Development) Act, 2016](https://www.indiacode.nic.in/handle/123456789/2158?locale=en)
- SARFAESI/DRT matters: secured-creditor enforcement, DRT remedy, DRAT appeal.
  Source: [SARFAESI Act, 2002](https://www.indiacode.nic.in/handle/123456789/2006?view_type=browse)
- Family matters: maintenance, custody, settlement efforts, decree/order enforcement.
  Source: [Family Courts Act, 1984](https://www.indiacode.nic.in/handle/123456789/14063?locale=en)
- Personal-data handling: provider payloads contain litigant, advocate, party, address, FIR, and possibly sensitive facts; retention and deletion behavior must be explicit before beta.
  Source: [Digital Personal Data Protection Act, 2023](https://www.indiacode.nic.in/handle/123456789/22037?locale=en)

### Legal Research And Judgment Sources

These sources are not court-status sources for a user's matter, but they can support later research, authority linking, and AI grounding:

- eCourts Judgment Search supports search by bench, case type, case number, year, party, judge, Act, section, decision date, and full text.
  Source: [Judgment Search Portal](https://doj.gov.in/judgment-search-portal/)
- Indian Kanoon API supports search, document fetch, fragments, and legal-document metadata, including citation-aware workflows.
  Source: [Indian Kanoon API documentation](https://api.indiankanoon.org/documentation/)
- Supreme Court neutral citations and eSCR can support authority normalization later.
  Source: [Supreme Court neutral citation](https://www.sci.gov.in/neutral-citation/)

### Competitive/Product Pattern Research

Indian legal-ops products and case-management products consistently market:

- Automatic case/hearing/order updates.
- Cause-list and daily docket views.
- Deadline and task tracking.
- Order-to-actions.
- Limitation clocks.
- Client updates.
- MIS/reporting.
- Litigation portfolio tracking.

Sources:

- [Provakil](https://provakil.com/)
- [VakilDesk](https://vakildesk.cloud/)
- [LegalBird](https://legalbird.in/)
- [Case Bench](https://casebench.in/)

This supports the OmInsights product thesis: normalized provider evidence is valuable only if it feeds readiness, obligations, freshness, and trust.

## Original Normalization Gap Baseline

This section is the original baseline that justified the current implementation checkpoint above. For current runtime truth, use the "Current Business Service Implementation Checkpoint" section first.

At the time of the baseline review, Business Service normalization captured:

- `matter`: CNR, court name/type, case type, case number, filing/registration numbers, status/stage/current purpose, title, parties, advocates, acts/sections, next/filing/registration/decision/first/last hearing dates, last business text, provider modified time, disposal/contested status, duration/counts, district/state/judges, warnings/trust.
- `timeline_events`: merged `businessOnDateEntries` and `historyOfCaseHearings`.
- `orders`: `judgmentOrders`, `interimOrders`, `orders`, `orderDetails`, and `files.files` markdown enrichment.
- `obligation_candidates`: intentionally empty on first import.
- `change_signals`: intentionally empty on baseline import.

The baseline review identified these high-value raw fields as gaps:

| Raw evidence | Current state | Product value |
| --- | --- | --- |
| `interlocutoryApplications` | Not normalized | Pending IAs, stay/injunction/reply readiness, active urgency. |
| `processes` | Not normalized | Summons, warrants, notices, service blockers, court progress blockers. |
| `linkCases` | Not normalized | Connected cases, appeals, grouped matter risk. |
| `taggedMatters` | Not normalized | Provider-linked related matters. |
| `earlierCourtDetails` | Not normalized | Transfer/appeal/lower-court history. |
| `firDetails` | Not normalized | Criminal identity, police station, offence context. |
| `caveatDetails` | Not normalized | Caveator/caveatee risk and ex parte safeguards. |
| `notices` | Not normalized | Notice/service/compliance evidence. |
| `filedDocuments` | Not normalized | Filed document/proof history when provider supplies it. |
| Registry defects / objections / office report fields | Not normalized | Pre-listing or listing blockers; defects must be cured before progress. |
| `subordinateCourt` | Not normalized | Lower-court/source-court context for appeals, revisions, transfers, and SLPs. |
| `listingDates` | Not normalized | Listing chronology and freshness signal. |
| `acts`, `actsSections`, `actsAndSections`, `sections` | Flattened only | Act/section/order/rule/article context drives archetype, limitation review, criminal seriousness, and special-statute readiness. |
| `caseCategoryFacetPath` | Not normalized | Practice-area/category intelligence. |
| `descriptions.enumLookup` | Not used | Human-readable labels for case type, court code, bench, section. |
| `filingToFirstHearingDays` | Not normalized | Court speed/context metric. |
| `caseAiAnalysis` | Not normalized | Provider AI evidence, must be quarantined and reviewed. |
| Search facets/AI keywords | Pass-through only | Discovery and case-type hints, lower trust than Case Detail. |
| Cause-list entries | Pass-through only | Today's/next listing, board/room/court no evidence, listing number, internal case number, pagination, and available-date evidence. |
| Timeline compliance language | Present only as raw text | "Steps", reply, affidavit, compliance, and service directions should prioritize AI/lawyer review. |
| Timeline party/appearance side text | Present only as raw text | Appearance, absence, ex parte, personal appearance, and counsel-side evidence affect hearing readiness. |
| Timeline adjournment/no-progress reasons | Present only as raw text | Judge on leave, counsel request, no steps, await record, or no effective hearing explain why a matter is stuck. |
| Timeline monetary direction language | Present only as raw text/order AI | Costs, deposit, security, compensation, court fee, and interim compensation are financially important directions. |
| Appeal lower-court context | Partially covered by earlier court fields only | Appeals/revisions need impugned/lower-court decision context for readiness. |
| Provider transport/error states | Routed as errors, not normalized evidence | Account/rate/credit/provider errors must stay separate from court truth and from "case not found." |

## Normalization Target

The normalized payload should remain one provider-neutral import result, but become richer:

```json
{
  "matter": {},
  "court_context": {},
  "alternate_identifiers": [],
  "legal_provisions": [],
  "parties": [],
  "timeline_events": [],
  "procedural_signals": [],
  "monetary_direction_hints": [],
  "orders": [],
  "applications": [],
  "process_events": [],
  "notices": [],
  "filed_documents": [],
  "registry_defects": [],
  "criminal_context": {},
  "connected_matters": [],
  "lower_court_context": [],
  "caveats": [],
  "cause_list_entries": [],
  "provider_analysis": {},
  "provider_transport": {},
  "quality": {
    "archetype": {},
    "checks": [],
    "warnings": [],
    "source_coverage": {}
  },
  "obligation_candidates": [],
  "change_signals": []
}
```

The implementation can add these families to `LegalMatterImportPreviewResponse` and `LegalCourtSnapshot.normalized_payload` first. Persisting every family into separate long-lived collections can be staged. Snapshot provenance must come first.

## Source Precedence

| Source | Use as | Trust |
| --- | --- | --- |
| Lawyer-confirmed fields | Business-owned truth | Highest. Do not overwrite automatically. |
| Court order PDF/text uploaded or linked by user | Strong source evidence | High after file processing/provenance. |
| Provider Case Detail | Primary external court data | Needs review; strongest provider source. |
| Provider Cause List | Listing/freshness evidence | Needs review; can conflict with Case Detail. |
| Provider Case Refresh ack | Transport state only | Not court truth until Case Detail fetched. |
| Provider transport/error envelope | Operational evidence | Explains why data could not be checked; never court truth. |
| Provider Search | Discovery evidence | Lower trust; may be incomplete/faceted. |
| Provider Order AI / `caseAiAnalysis` | AI-derived helper | Low until reviewed; never fact authority. |
| Legal research/judgment sources | Authority/research evidence | Separate from matter factual truth. |

## Universal Evidence Envelope

Every new normalized evidence family should use this metadata shape or equivalent fields:

```json
{
  "provider": "ecourts_india",
  "source_type": "case_detail",
  "source_ref": "raw_payload.data.courtCaseData.interlocutoryApplications[0]",
  "raw_keys": ["regNo", "particular", "status"],
  "applicability": "expected",
  "presence": "present",
  "trust_state": "ai_extracted_needs_review",
  "source_warnings": [],
  "quality_score": null
}
```

Allowed `applicability` values:

| Value | Meaning |
| --- | --- |
| `expected` | Based on archetype/stage, this family or field should usually be present. |
| `not_applicable` | Correctly absent for this archetype. |
| `provider_optional` | Useful if present, but absence is not a warning. |
| `unknown` | The system cannot determine whether absence is meaningful. |

Allowed `presence` values:

| Value | Meaning |
| --- | --- |
| `present` | Provider supplied meaningful data. |
| `empty_valid` | Empty is acceptable for this archetype/stage. |
| `missing_from_provider` | Expected but missing, and expected status is evidence-backed by raw payload shape, fixture, official docs, or approved policy. |
| `invalid` | Present but malformed/generic/unusable. |
| `conflict` | Conflicts with another provider source or internal state. |
| `not_supported` | Provider/source does not support this family for this court/archetype. |

Recommended trust-state addition:

| Value | Meaning |
| --- | --- |
| `provider_ai_needs_review` | Provider supplied AI analysis or AI keywords. Useful context, but not source truth and not lawyer verified. |

If adding this enum value creates avoidable implementation churn in the first patch, provider AI can initially use `ai_extracted_needs_review` with `source_type = "provider_ai"`. The contract target remains a distinct provider-AI review state.

## Core Normalized Families

### 1. Matter Identity

Capture:

- CNR.
- CNR court code.
- CNR case number/year.
- Case number.
- Diary number / diary year where provider supplies it.
- Internal case number where provider supplies it.
- Old case number, new case number, renumbered case number, or transferred case number where provider supplies it.
- Filing number/date.
- Registration number/date.
- Case type raw/code.
- Case type display label.
- Case type full/statute label.
- Case category and category path.
- Status raw.
- Lifecycle status.
- Stage/current purpose.
- Title derived from parties.

Quality checks:

- CNR should normalize to uppercase and have valid length/shape when present.
- At least one durable identity must exist: CNR, case number, registration number, or filing number.
- If diary/internal/old numbers exist, preserve them as alternate identifiers; do not promote them over CNR or registered case number without source evidence.
- Case type code should use enum label if available, but preserve raw.
- Search result without title should derive title from parties, not invent it.
- Case category from case data can be free text; do not force enum.

### 1A. Legal Provisions

Capture:

- Raw provision text from `acts`, `actsSections`, `actsAndSections`, `sections`, provider AI, or order text.
- Act/statute name when separable.
- Section/article/order/rule/regulation number when separable.
- Provision family: civil procedure, criminal offence, criminal procedure, evidence, special statute, constitutional, tax, tribunal, unknown.
- Statute era where relevant: IPC/BNS, CrPC/BNSS, Evidence Act/BSA, or unknown.
- Source context: matter field, search filter, order AI, order text, timeline text.

Quality checks:

- Preserve the raw provision string even when parsing succeeds.
- Do not auto-convert IPC to BNS, CrPC to BNSS, or Evidence Act to BSA; store both only if the source supplies both or a separate lawyer-reviewed mapping is later approved.
- `actsAndSections` search coverage is limited and exact-format sensitive; absence in Search is not proof the matter has no statutory provisions.
- Criminal FIR, NI 138, arbitration, writ, tax, IBC/company, consumer, RERA, SARFAESI/DRT, NGT, and special-statute matters should carry legal-provision evidence when the raw source supplies it.
- Provision parsing should be tolerant: `U/O 39 R 1&2 CPC`, `S. 138 NI Act`, `u/s 420 IPC`, `Art. 226`, and `Section 9 Arbitration Act` should preserve source text even if structured fields are partial.

### 2. Court Context

Capture:

- Court type.
- Court hierarchy level: Supreme Court, High Court, district/subordinate court, tribunal, consumer forum, unknown.
- Court name.
- Court code.
- Court number/court room when present.
- Court complex code.
- District and state names/codes.
- Establishment.
- Court division/bench suffix where provider supplies it.
- Bench name/type.
- Judicial section raw/code/display label.
- Judge names.
- Judge codes.
- Coram/bench composition where present.

Quality checks:

- If court code exists and enum lookup has label, store both.
- `courtNo` and `court` are not interchangeable.
- Supreme Court state code `SC` means India/Supreme Court in provider court-structure data, not a geographic state.
- High Court/Supreme Court/tribunal code formats should be preserved even if not recognized.
- Judge names should be list-normalized and deduped.
- Missing court name with no code is warning-level for Case Detail.

### 3. Parties And Advocates

Capture:

- Petitioners/appellants/complainants/plaintiffs.
- Respondents/defendants/accused/opposite parties.
- Party serial numbers/side labels where provider supplies them.
- Party capacity where provider supplies it: guardian, next friend, legal representative, corporation, government body, insurer, owner, driver, employer, employee, landlord, tenant, decree holder, judgment debtor.
- Petitioner-side advocates.
- Respondent-side advocates.
- Party-to-advocate mapping where provider supplies it.
- Advocate enrollment/bar code if provider supplies it.
- Advocate-on-record/Vakalatnama/power-of-attorney status if provider supplies it.
- Hidden/sealed party indicator if provider supplies it.
- Optional representation-side hint for import UX, based on archetype and side labels. It is advisory only and cannot become saved representation without lawyer selection.

Quality checks:

- Do not infer client/opponent from provider party names or party order. Imported matters must keep court parties as `court_record_facts` and store lawyer/workspace truth in `representation_context`.
- On initial import, expose exact petitioner/respondent party options. A default side hint may be suggested only when source-backed, but the lawyer must still confirm the exact party or parties represented.
- Never auto-assign represented party or derived display role without lawyer confirmation.
- If the current user/business appears to be acting as advocate and Vakalatnama/power-of-attorney status is missing or defective, create a readiness prompt, not a provider-quality blocker.
- Preserve provider names as source evidence.
- At least one side should be present unless provider indicates hidden/sealed/unknown.
- Deduplicate exact repeated names only; do not fuzzy-merge Indian names automatically.
- Preserve original script, transliteration, misspelling, and spacing as source evidence; lawyer-owned fields correct them later.

### 4. Dates And Freshness

Capture:

- Filing date.
- Registration date.
- First hearing date.
- Last hearing date.
- Next hearing date.
- Decision/disposal date.
- Provider `entityInfo.dateCreated`.
- Provider `entityInfo.dateModified`.
- Import/refresh `checked_at`.
- Filing-to-first-hearing days.
- Case duration days.

Quality checks:

- Attempt date parsing in this order: full ISO datetime, `YYYY-MM-DD`, `DD-MM-YYYY`, `DD/MM/YYYY`, `DD.MM.YYYY`.
- Preserve raw date text when parsing fails and attach `date_parse_failed: true` or an equivalent quality warning.
- Do not assume one date format for an entire response; provider payloads can mix API dates and display dates.
- Next date in the past on an active matter is a stale-data warning.
- Missing next date in active/pending matter is a warning.
- Missing next date in disposed matter is valid.
- Decision date before filing date is an invalid-date warning.
- First hearing before filing date is an invalid-date warning.
- `provider_data_modified_at` older than latest known timeline/order date is a warning.
- `checked_at` is not the same as provider modified date; UI copy must separate them.

### 5. Lifecycle And Stage

Capture:

- Raw court status.
- Normalized lifecycle: active, stayed, disposed, abated, transferred, unknown.
- Disposal type/raw disposal type.
- Contested status.
- Stage/current purpose.
- Purpose of listing.
- Terminal-status evidence source.

Quality checks:

- Separate provider transport status from court status.
- Do not infer disposed solely from generic words inside unrelated text.
- Disposed/closed/dismissed/decreed/withdrawn/compromised/settled/acquitted/convicted/discharged can be terminal evidence if sourced from status/disposal/order context.
- Stay granted/stayed should not be treated as disposed.
- Stay vacated/refused/rejected should not be treated as stayed.
- Transferred can be terminal for the source court but not necessarily for the matter.
- Distinguish case-level stay from order-level or relief-specific stay.
- Stay of proceedings can make lifecycle `stayed`; stay on execution of a decree, stay on an impugned order, or interim injunction usually keeps matter lifecycle active while adding a stayed-order/interim-relief signal.
- Interim injunction or interim stay language should not automatically change matter lifecycle to `stayed`.

### 6. Timeline Events

Capture:

- Hearing/business date.
- Business/proceeding text.
- Purpose.
- Next purpose.
- Next hearing date given on that date.
- Judge/court officer/bench.
- Petitioner-side appearance text if the row supplies it.
- Respondent-side appearance text if the row supplies it.
- Advocate/counsel appearance text if the row supplies it.
- Absence/ex parte/personal-appearance hints.
- Adjournment reason or no-effective-hearing reason when visible.
- Court shorthand/code text such as `FP`, `CN`, `CE`, `arg`, `await LCR`, or `TCR`.
- Lower-court record / trial-court record status hints such as awaited, called for, received, not received.
- Source family: business-on-date, hearing history, order-only, cause-list.
- Attached order ids.
- Boolean/source hint fields such as `has_compliance_direction`, `has_steps_direction`, `has_service_direction`, and `has_deadline_language`.
- Boolean/source hint fields such as `has_costs_direction`, `has_deposit_direction`, `has_security_direction`, `has_compensation_direction`, and `has_personal_appearance_direction`.

Quality checks:

- Merge rich `businessOnDateEntries` and compact `historyOfCaseHearings` by hearing/business date.
- Prefer rich business text for lawyer-visible factual history.
- Preserve compact purpose/judge fields when rich entry lacks them.
- Do not treat compact `hearingDate` as event date if provider shape indicates it is actually next date.
- Deduplicate same-date rows only when source content is substantively the same.
- Timeline count should be comparable with provider `hearingCount`; mismatches become diagnostics, not hard failure.
- Flag obvious compliance/steps/deadline language in business text for downstream extraction priority. Examples: "steps", "file reply", "compliance affidavit", "within 30 days", "within two weeks", "by next date", "serve notice", "take fresh steps".
- Flag but do not conclude on appearance/absence language. Examples: "ex parte", "absent", "called absent", "personal appearance", "presence dispensed", "appearance exempted", "accused present", "counsel absent".
- Flag adjournment/no-progress reasons when visible. Examples: judge on leave, lawyers abstain, counsel request, no steps, await LCR/TCR/R&P/record, process not returned, notice unserved, no effective hearing.
- Flag monetary direction language for review. Examples: costs, deposit, security amount, compensation, interim compensation, court fee, process fee, fine, arrears, back wages.
- Do not expand court shorthand unless a reviewed glossary exists for that court/source. Preserve the abbreviation and source row.
- Do not deterministically create obligations from these flags alone. The flag means "review this text"; exact duty, party, proof, and due date require AI extraction plus lawyer review or manual confirmation.

### 6A. Procedural Signals And Monetary Hints

This section is deliberately a hint layer, not a task engine.

Capture:

- Compliance/steps/deadline hints.
- Service/process hints.
- Appearance/absence/ex parte/personal-appearance hints.
- Adjournment/no-progress hints.
- Lower-court-record hints.
- Costs/deposit/security/compensation/court-fee hints.
- Source ref to the timeline row, order text, order AI, registry defect, or cause-list entry.

Quality checks:

- Hints can raise attention priority and route source refs to AI extraction.
- Hints must not become confirmed obligations, amounts, deadlines, or legal conclusions without extraction confidence and lawyer review.
- Monetary hints are especially sensitive: "costs" can mean costs imposed, costs waived, no costs, or costs paid. Preserve surrounding text.

### 7. Orders And Files

Capture:

- Interim orders.
- Final/judgment orders.
- Order date.
- Order type/title.
- Order URL/filename.
- Provider file records.
- Markdown/text availability.
- Provider AI analysis availability.
- PDF status and download safety state.

Quality checks:

- Deduplicate CNR-prefixed provider filenames against bare order filenames.
- Preserve both provider order metadata and file markdown source.
- Do not call provider Order AI by default during import/refresh.
- Provider AI analysis must be marked provider-derived and review-required.
- If `orderCount`, `interimOrderCount`, or `judgmentCount` differs from normalized orders, emit count mismatch warning.
- Order URL host and filename must pass allow-list safety before download.

### 8. Interlocutory Applications

Capture:

- IA registration number.
- IA type/particular.
- Classification.
- IA nomenclature/code where provider supplies it.
- Filed by.
- Filing date.
- Status.
- Remark/order result.
- Linked order/source ref if available.

Quality checks:

- In civil, writ, commercial, arbitration, company, IBC, and many appellate matters, IAs are expected-but-can-be-empty.
- If `iaCount > 0` but no normalized IA records exist, emit mismatch warning.
- If IA status is pending and next hearing is near, readiness should later treat it as high-value context.
- Stay/injunction/bail/interim relief IAs should receive urgency tags, but not legal advice.
- Common IA categories should be classified when source text supports it: interim relief, vacating stay, early hearing, intervention/impleadment, amendment, ex parte ad interim relief, injunction, exemption from personal appearance, security amount, change/discharge of advocate-on-record, documents on record, withdrawal, certified-copy exemption, substitution/LR, setting aside abatement, compromise, substituted service, court-fee exemption, bail/interim bail/anticipatory bail, recall of bailable or non-bailable warrant, and extension of time.
- IA numbers like `0`, `NA`, or generic blank values are invalid.

### 9. Process Events

Capture:

- Process id.
- Process date.
- Process title/type.
- Process status if available.
- Party/recipient if available.
- Service outcome if available.

Quality checks:

- Processes include summons, warrants, bailable warrants, notices, proclamation/attachment, and production summons.
- If active matter stage/purpose indicates summons/notice/service but no process data exists, mark provider_optional or missing depending on archetype confidence.
- Unserved/returned process is a readiness blocker.
- Bailable/non-bailable warrant signals are critical in criminal or enforcement-like matters.

### 10. Notices And Filed Documents

Capture:

- Notice id/type/date/status/recipient.
- Filed document name/type/date/filed by/status if provider supplies it.
- Defect/objection indicators if provider supplies them.
- Office report / registry status / scrutiny status if provider supplies it.
- Defect curing date, defect status, objection text, and branch/registry source if provider supplies it.
- Vakalatnama/power-of-attorney filing status if surfaced through filed documents or registry objections.

Quality checks:

- Many courts do not expose filed pleadings publicly; absence should usually be provider_optional, not a warning.
- If provider says document list exists/count is nonzero but array is empty, emit mismatch.
- Do not imply complete pleadings are available from eCourts unless provider actually supplies them.
- Pending uncured registry defects in an active matter are high-severity readiness blockers, because the matter may not progress or list normally until cured.
- Missing registry-defect data is usually provider_optional unless provider explicitly indicates defects exist.
- If an appeal/revision/writ/common objection indicates missing certified copy, translation, caveat report, proof of service, court fee, listing proforma, or Vakalatnama/power of attorney, normalize it as a registry defect/objection item rather than plain filed-document text.

### 11. Criminal Context

Capture:

- FIR number.
- FIR year.
- Police station.
- District/state.
- Offence sections/Acts.
- Accused/complainant mapping if provider supplies it.
- Bail/remand/pre-trial indicators.
- Charge/framing stage if visible.

Quality checks:

- FIR is expected for police-report criminal cases when case type/stage/raw fields indicate FIR-based matter.
- FIR may be not_applicable for criminal complaint, NI 138, contempt, or private complaint matters.
- Offence sections are high-value; missing sections are warning-level when criminal archetype is confident.
- Bail/remand/pre-trial fields are provider_optional unless case type indicates bail/remand.
- Do not infer guilt, liability, or merits from sections/status.

### 12. Caveats

Capture:

- Caveat number.
- Caveator.
- Caveatee.
- Filing date.
- Advocate.
- Status/expiry if available.
- Linked matter/case if available.

Quality checks:

- Caveat data is expected when case type is caveat or raw caveat fields are present.
- Caveat absence in ordinary civil/criminal matters is empty_valid or provider_optional.
- Caveat presence should trigger ex parte/readiness attention later.

### 13. Connected And Transferred Matters

Capture:

- Linked cases.
- Tagged matters.
- Earlier court details.
- `subordinateCourt` details.
- Transfer details.
- Appeal/lower-court case numbers when available.
- Lower/subordinate court name.
- Lower/subordinate court case number.
- Lower/subordinate court decision/order date.
- Lower/subordinate court outcome/disposal if provider supplies it.
- Impugned order/judgment reference if provider supplies it.
- Lower-court-record status if provider supplies it or timeline indicates it: LCR, TCR, R&P, records called, records awaited, records received.
- Relationship if inferable from provider label only.

Quality checks:

- Connected case number `0`, blank, `NA`, or placeholder is invalid.
- Do not assume relationship direction unless provider states it.
- Transfer details should not overwrite current court without explicit current-court source.
- Appeal/revision/writ matters often require lower-court context; missing earlier-court details is provider_optional unless provider count/field indicates it should exist.
- For appeal/revision archetypes, lower-court/impugned-order context is high-value readiness context. If missing, create a medium prompt that the lawyer may need to link the lower-court order/judgment.
- For second appeals, revisions, and writs challenging orders, do not pretend readiness is complete without either provider lower-court context or lawyer-linked impugned order documents.
- For SLP/review/appeal workflows, diary/AOR/impugned-order/lower-court or tribunal references should be preserved as source evidence when available.
- If timeline says LCR/TCR/R&P is awaited or not received, readiness should show "record awaited" as a blocker/prompt even when next date exists.

### 14. Cause List Entries

Capture:

- Listing date.
- Court/court number/court room.
- Judge/bench.
- Case number/CNR.
- Internal case number where provider supplies it.
- Parties.
- Purpose/stage.
- Board/serial position if provider supplies it.
- Listing number where provider supplies it.
- Cause-list type.
- Listing category such as fresh, after notice, regular, supplementary, advance, pronouncement, deletion, urgent, or admission when provider supplies it.
- Returned count, limit, offset, and next-offset derivation for paginated result sets.
- Cause-list available-date metadata if fetched.
- Entry `dateCreated` and `dateModified` if provider supplies them.
- Source request filters.

Quality checks:

- Cause List is listing evidence, not full case truth.
- Cause-list next date should be cross-checked with Case Detail next date.
- If Cause List says listed today and Case Detail has stale/missing next date, raise conflict/freshness warning.
- Offset pagination metadata must be preserved for multi-page searches.
- Case numbers and judge fields can be arrays. Normalize list shape without discarding multiple judges/case numbers.
- `courtNo` must not be confused with internal `court`.
- Cause-list type affects attention priority: daily/main list is today's board evidence, advance list is future planning evidence, supplementary list often means later-added or urgent matters, pronouncement lists indicate judgment/order delivery, and deletion notes can cancel an expected listing.
- Supplementary/urgent/bail/injunction/contempt listings should receive higher readiness attention, but not automatic legal conclusions.

### 15. Provider Analysis And AI Keywords

Capture:

- Provider `caseAiAnalysis`.
- Order AI analysis if explicitly fetched.
- AI keywords from search.
- AI-extracted statutes/case law/counsel appearance/directions/costs/deposits from provider AI.
- Coverage/availability metadata.

Quality checks:

- Always mark provider AI as AI-derived and review-required.
- Prefer `trust_state = provider_ai_needs_review` once the enum exists; until then use `source_type = "provider_ai"` and a review-required trust state.
- Do not persist provider AI as lawyer-verified fact.
- Do not use provider AI as the sole source for deadlines, obligations, or legal conclusions.
- If provider AI conflicts with raw court fields, raw court fields win and conflict is logged.

### 16. Provider Transport And Operational State

Capture:

- Provider request id / meta request id.
- Request kind.
- Provider HTTP/status code where available.
- Provider error code and message where available.
- Retry-after or rate-limit metadata where available.
- Account/credit/subscription state errors where available.
- Validation errors such as invalid CNR or invalid filename.
- Whether a refresh was queued, accepted, polled, completed, unavailable, or timed out.

Quality checks:

- Provider transport state is not court status.
- `CASE_NOT_FOUND` is different from invalid CNR, insufficient credits, subscription required, inactive account, invalid token, rate limit, or upstream outage.
- If provider returns account/rate/credit/auth errors, UI copy should say court data could not be checked, not that the court has no record.
- Refresh acknowledgement is not refreshed court truth until a Case Detail payload is fetched and normalized.
- Store provider request ids and safe error codes for support/debugging; never store tokens.

## Archetype Classifier

The normalizer should classify a matter into one primary archetype and optional secondary tags.

Inputs:

- Case type/code/raw/full label.
- Case category/path.
- Court type.
- Judicial section.
- Acts/sections.
- FIR presence.
- Party labels.
- Stage/purpose keywords.
- Provider endpoint/source.

Suggested archetypes:

| Archetype | Detection hints | Why it matters |
| --- | --- | --- |
| `civil_suit` | OS, CS, civil suit, original suit, specific performance, injunction | Summons, pleadings, IAs, evidence, judgment/decree, execution. |
| `civil_appeal_revision` | FA, RFA, SA, CMA, CRP, appeal, revision | Lower-court record, stay, delay/limitation, connected matter. |
| `execution` | EP, execution, decree holder, judgment debtor | Process, attachment, payment, obstruction, decree enforcement. |
| `writ_pil` | WP, writ, PIL, constitutional/admin category | Notices, counter affidavit, interim stay, government respondents. |
| `commercial` | commercial suit, Commercial Courts Act, summary judgment | Strict timelines, document schedule, case management hearings. |
| `arbitration` | arbitration petition/application, section 9/11/34/37 | Interim measures, appointment, award challenge/enforcement. |
| `criminal_fir` | FIR details, police station, sessions trial, CC with FIR, BNS/IPC sections | FIR/offences, summons/warrant, bail/remand, charge, trial. |
| `criminal_complaint` | complaint case, private complaint, no FIR | Complainant/accused, process issuance, evidence, summons. |
| `bail_remand` | bail, anticipatory bail, remand, pre-trial | Urgent next date, custody/bail status, order criticality. |
| `ni_138` | Section 138/NI Act/cheque dishonour | Summons, affidavit evidence, compensation, compounding, appeal deposit. |
| `family` | maintenance, custody, guardianship, divorce, Family Court | Settlement, interim maintenance, custody/access, sensitive party data. |
| `consumer` | consumer complaint, CDRC, deficiency, unfair trade | Complaint, OP response, evidence, order, appeal deadlines. |
| `mact` | MACT, motor accident claim, compensation | Award, insurer/owner/driver, medical proof, execution/payment. |
| `nclt_ibc_company` | CP, CA, IBC, NCLT/NCLAT, company petition | Applications, insolvency stages, orders, related corporate proceedings. |
| `sarfaesi_drt` | SARFAESI, DRT, DRAT, secured asset | Possession/sale notices, DRT/DRAT appeal, deposit/compliance. |
| `rera` | RERA, real estate authority/appellate tribunal | Complaint/adjudication/appeal, project/allottee context. |
| `tax_tribunal` | ITA, GST, tax appeal/reference/tribunal | Assessment/order/appeal context, authority links. |
| `service_labor` | service matter, labour, industrial dispute, CAT, tribunal | Employment/service status, reinstatement, back wages, government employer context. |
| `rent_tenancy` | rent control, eviction, landlord/tenant | Possession, arrears, deposit, eviction/stay/order execution. |
| `land_acquisition` | LA, land acquisition, compensation/reference | Award/reference, compensation, government/acquiring body, appeal. |
| `probate_testamentary` | probate, testamentary, succession, letters of administration | Estate parties, caveats, citations/notices, grant/revocation. |
| `contempt` | contempt petition/case | Compliance with prior order, apology/purge, personal appearance. |
| `environment_ngt` | NGT, environmental, pollution control | Tribunal forum, compliance directions, reports, regulatory bodies. |
| `supreme_court_slp_review_curative` | SC, diary number, AOR, SLP, review, curative, office report | Diary/AOR identity, office reports/defects, IAs, impugned order, listing category. |
| `intellectual_property` | trademark, copyright, patent, design, IPD, passing off | Injunctions, interim relief, evidence, commercial/IP forum context. |
| `domestic_violence_maintenance` | DV Act, maintenance, protection order, residence order | Sensitive data, interim maintenance/protection, service, compliance. |
| `revenue_municipal_property` | revenue, mutation, assessment, municipal, gram panchayat, tahsildar | Forum hierarchy, government body, land/property record/order context. |
| `election_petition` | election petition, Representation of People, recount, nomination | Strict procedure, sensitive public-party context, evidence, expedited attention. |
| `caveat` | caveat case type or caveat fields | Caveator/caveatee, ex parte prevention. |
| `unknown` | insufficient evidence | Avoid false mandatory warnings. |

Narrow domain labels should usually be secondary tags first. Do not create a special schema for every Act unless the raw provider starts returning durable structured fields that need their own lifecycle.

Classifier output:

```json
{
  "primary": "criminal_fir",
  "secondary": ["bail_remand"],
  "confidence": "high",
  "reasons": [
    "firDetails present",
    "caseType includes Bail Application",
    "acts_sections include BNS/IPC"
  ]
}
```

## Quality Matrix

Severity levels:

| Severity | Meaning | Import behavior |
| --- | --- | --- |
| `blocker` | Cannot safely identify the court record. | Do not confirm import without user correction. |
| `high` | Record can import, but important expected legal evidence is missing/conflicting. | Show warning; readiness must mention. |
| `medium` | Useful field missing or inconsistent. | Store warning; UI can show in source inspection. |
| `low` | Provider oddity or optional gap. | Store diagnostic; no user alarm by default. |

Universal checks:

| Check | Applies when | Severity | Expected behavior |
| --- | --- | --- | --- |
| Meaningful identity present | All Case Detail imports | Blocker | CNR/case number/registration/filing number required. |
| CNR shape valid when present | CNR present | High | Normalize uppercase; warn on invalid shape. |
| Court status not transport status | All | High | Ignore queued/completed/processing as court status. |
| Source refs present | All normalized families | High | Every item has traceable source ref. |
| Generic values stripped | All | Medium | Treat NA/UNKNOWN/-/0 placeholders as missing. |
| Date parse or raw preserved | All dates | Medium | Keep raw text and warning if parse fails. |
| Party data present or hidden reason | Case Detail | Medium | Warn if both sides empty with no explanation. |
| Court identity present | Case Detail | Medium | Court name or code expected. |
| Count-array consistency | Counts present | Medium | Compare hearing/order/IA counts to normalized arrays. |
| Snapshot provenance | All imports | High | Store raw/redacted and normalized payload. |
| Mixed Indian/API date formats | All dates | Medium | Try ISO, `YYYY-MM-DD`, `DD-MM-YYYY`, `DD/MM/YYYY`, `DD.MM.YYYY`; preserve raw on failure. |
| Original script preservation | Names/text fields | Medium | Preserve source script/transliteration; no fuzzy cross-script merge. |
| Structured provision preservation | Acts/sections/provisions present | High | Preserve raw plus best-effort structured act/section/rule/article fields. |
| Alternate identifier preservation | Diary/internal/old case numbers present | Medium | Store as alternate identifiers with source refs; do not overwrite primary CNR/registered case identity. |
| Provider transport separated | Provider error/ack state present | High | Do not map provider auth/rate/credit/refresh/validation states into court status. |

Lifecycle checks:

| Check | Applies when | Severity | Expected behavior |
| --- | --- | --- | --- |
| Active matter has next date or freshness explanation | Active/pending | High | Missing next date warning unless cause-list/order explains. |
| Disposed matter has terminal evidence | Disposed/closed | Medium | Expect decision date/disposal type/order/status source. |
| Stayed is not disposed | Stayed status | High | Normalize lifecycle as stayed. |
| Transferred is source-court terminal only | Transfer status | Medium | Do not mark entire matter dead without context. |
| Past next date | Active/pending | High | Mark stale unless checked after date and no update. |
| Order-level stay vs case-level stay | Stay/injunction language | High | Keep lifecycle active for order-specific/interim relief; only case-level stay changes lifecycle. |
| Procedural shorthand preserved | Timeline/stage has short court codes | Medium | Preserve raw shorthand; expand only with reviewed glossary/source confidence. |
| No-progress/adjournment reason surfaced | Adjournment or no effective hearing text present | Medium | Store reason hint for readiness; do not blame a party unless source text says so. |
| Monetary direction hint surfaced | Costs/deposit/security/compensation/court-fee text present | High | Flag for extraction/review with surrounding text; do not create confirmed amount/due date by regex. |

Archetype checks:

| Archetype | Expected fields/families | Valid absence | High-risk missing/conflict |
| --- | --- | --- | --- |
| Civil suit | Parties, court, stage, summons/process when stage indicates service, IAs, orders, timeline | FIR | Active no next date; process stage but no process evidence; IA count mismatch. |
| Civil appeal/revision | Lower/earlier court, impugned order/judgment, stay/IAs, next date | FIR | Appeal matter with no connected/lower-court source or linked impugned order prompt. |
| Execution | Decree/execution identifiers, process/attachment/payment status, parties as DH/JD if available | FIR | Active execution with no process/timeline; terminal payment/disposal conflict. |
| Writ/PIL | Government respondents, bench/judicial section, notices/counter stage, interim orders | FIR | Next date missing in active urgent writ; stay order not surfaced. |
| Commercial | Case management stage, pleadings/evidence/order schedule, IAs | FIR | Summary judgment/interim order missed; document schedule not captured if raw has it. |
| Arbitration | Section context, interim measures, award/challenge/enforcement stage | FIR | Section 9/34/37 matter without order/stage classification. |
| Criminal FIR | FIR, police station, offence sections, accused/complainant, process/bail/remand/charge stage | Civil decree/execution fields | FIR missing despite FIR-based hints; offence sections missing; warrant/bail signal not captured. |
| Criminal complaint | Complainant/accused, process issuance, evidence, orders | FIR can be not_applicable | Process stage but no process evidence; accused/respondent missing. |
| Bail/remand | Bail type, next date, order status, custody/remand hints if present | Civil process fields | Order missing after bail hearing; no next date/freshness explanation. |
| NI 138 | NI Act/Section 138, complainant/accused, summons, evidence affidavit, compensation/appeal deposit signals | FIR usually not_applicable | NI section missing despite case type; process/summons status missing when stage indicates it. |
| Family | Maintenance/custody/divorce type, settlement/counselling, interim orders, sensitive party handling | FIR unless criminal maintenance context | Sensitive names exposed without source handling; interim maintenance order missed. |
| Consumer | Complaint, OP/respondent, forum level, order/appeal stage | FIR | Appeal deadline prompt source missing after final order. |
| MACT | Accident claim, insurer/owner/driver if present, award/order, payment/execution | FIR unless connected criminal case | Award/order missed; claimant/respondent role not preserved. |
| NCLT/IBC/company | NCLT/NCLAT bench, petition/application type, CIRP/liquidation/order stage, IAs | FIR | Bench code missing; IA/application count mismatch; connected corporate matters missed. |
| SARFAESI/DRT | DRT/DRAT forum, secured asset/enforcement stage, possession/sale/order/appeal | FIR | DRT remedy/appeal stage not recognized; process/notice missed. |
| RERA | Authority/adjudicating officer/appellate tribunal, project/allottee context, order/appeal | FIR | Forum/appeal stage not normalized. |
| Service/labor | Employer/employee or government-service context, tribunal/forum, order/compliance | FIR | Reinstatement/back-wage/compliance directions missed. |
| Rent/tenancy | Landlord/tenant role, eviction/arrears/possession, stay/execution | FIR | Eviction/stay/order-execution signal missed. |
| Land acquisition | Award/reference, compensation, acquiring body, appeal | FIR | Award/compensation/order context missed. |
| Probate/testamentary | Estate/probate/citation/caveat context | FIR | Caveat/citation/probate grant signal missed. |
| Contempt | Prior order, compliance status, personal appearance | FIR | Compliance/purge/apology direction missed. |
| Environment/NGT | Tribunal/regulator, compliance reports, environmental directions | FIR | Compliance report/deadline signal missed. |
| Supreme Court/SLP/review/curative | Diary number, AOR, office report/defaults, IAs, impugned order/lower-court context, cause-list category | District-only fields | Diary/AOR/office-report/default signal missed; order-level stay confused with lifecycle. |
| Intellectual property | IP act/mark/patent/design/copyright context, injunction/IAs, commercial/IP forum | FIR | Interim injunction, mark/work/title context, or provision evidence missed when raw supplies it. |
| Domestic violence/maintenance | DV/maintenance/protection/residence order context, sensitive parties, interim orders | FIR unless connected criminal case | Protection/maintenance compliance or sensitive-display handling missed. |
| Revenue/municipal/property | Forum/government body, mutation/assessment/order, land/property identifiers if supplied | FIR | Forum hierarchy or impugned administrative order missed. |
| Election petition | Election statute/category, candidate/constituency if supplied, strict stage/listing, evidence | FIR | Case category/provision/stage not preserved. |
| Caveat | Caveator, caveatee, caveat number/date, advocate | Next hearing may be not_applicable | Caveat details missing when case type is caveat. |

Conflict checks:

| Conflict | Detection | Behavior |
| --- | --- | --- |
| Case Detail next date differs from Cause List listing date | Same CNR/case identity, different listing date | Mark conflict; latest checked source visible. |
| Provider says disposed but has future cause-list entry | Status/date conflict | Mark high warning; do not silently hide matter as disposed. |
| Count says orders exist but orders array empty | `orderCount > 0`, no orders | Medium/high depending on case stage. |
| IA count says IAs exist but no IA array | `iaCount > 0`, no applications | High for IA-heavy archetypes. |
| Timeline latest date newer than provider modified date | Date comparison | Freshness diagnostic. |
| Search result status differs from Case Detail | Same CNR | Case Detail wins; store search as discovery conflict. |
| Lawyer-verified field differs from provider | Existing matter update | Create reviewable change signal; do not overwrite. |
| Registry defect exists but matter appears ready | Defect/objection/office-report source present | Mark high readiness warning; do not show as fully ready. |
| Supplementary/deletion cause-list conflicts with expected listing | Cause-list type indicates urgent addition or deletion | Mark attention/conflict based on type and date. |
| Provider transport error shown as legal status | Error code/status is auth/rate/credit/subscription/validation/upstream | Mark operational failure; do not create court-status warning. |
| Provider AI conflicts with raw court field | Same fact from AI and raw court field differ | Raw court/source field wins; AI conflict logged for review. |

Security/privacy checks:

| Check | Applies when | Behavior |
| --- | --- | --- |
| Raw payload redaction | All snapshots | Redact secrets/tokens before storage. |
| Sensitive family detection | Family, matrimonial, domestic violence, juvenile, POCSO, sexual offence, adoption, custody, sealed/hidden party, mental health, HIV, POSH, in-camera hints | Preserve source but avoid broad display by default. |
| External URL safety | Orders/files | Allow-list host/scheme before download. |
| Provider AI quarantine | Provider AI fields | Store as review-required, not authoritative. |
| DPDP/data minimization posture | All personal data | Retain only for product purpose; expose deletion/retention behavior before beta. |

## Limitation Review Boundary

Limitation signals are valuable, but the product must not make legal conclusions in the normalization pass.

Allowed copy:

```text
Limitation review may be needed. This appeal was filed on 2026-05-10 and the case type suggests an appeal/revision workflow. Please verify limitation compliance from the impugned order date and applicable statute before relying on this matter as hearing-ready.
```

Disallowed copy:

```text
Limitation has expired.
This case is time-barred.
The appeal is within limitation.
```

Implementation rule:

- Normalization may capture filing date, decision/impugned order date, case type, appeal/revision archetype, and source references.
- Quality may create `limitation_review_prompt = true` with source reasons.
- Exact limitation computation, condonation advice, and expiry conclusions are out of scope until a separate lawyer-reviewed limitation engine is designed.

## Implementation Plan

### Phase 0: Approval And Playbook Hook

Deliverables:

- Approve this document or mark edits.
- After approval, add a short rule to `bs-vertical-depth-lld.md`: Legal provider normalization must be applicability-aware and source-ref backed.

No code changes before approval.

### Phase 1: Model Additions

Files:

- `om-insights-business-service/models/verticals/legal/imports.py`
- `om-insights-business-service/models/verticals/legal/enums.py`
- `om-insights-business-service/models/verticals/legal/providers.py`
- `om-insights-business-service/models/verticals/legal/__init__.py`

Add:

- Evidence envelope or shared base fields.
- `LegalAlternateIdentifierDraft`.
- `LegalProvisionDraft`.
- `LegalCourtContextDraft`.
- `LegalApplicationDraft`.
- `LegalProcessEventDraft`.
- `LegalNoticeDraft`.
- `LegalFiledDocumentDraft`.
- `LegalRegistryDefectDraft`.
- `LegalCriminalContextDraft`.
- `LegalConnectedMatterDraft`.
- `LegalLowerCourtContextDraft`.
- `LegalCaveatDraft`.
- `LegalCauseListEntryDraft`.
- `LegalProviderAnalysisDraft`.
- `LegalProviderTransportDraft`.
- `LegalProceduralSignalDraft` or timeline-event hint fields.
- `LegalMonetaryDirectionHintDraft` or procedural-signal subtype.
- `LegalRoleHintDraft`.
- `LegalNormalizationQualityReport`.
- `LegalNormalizationQualityCheck`.
- Archetype enum/literals.
- Optional `provider_ai_needs_review` trust state, or an equivalent source-type marker if the enum addition is deferred.

Design rule:

- Use Pydantic v2 models.
- Keep enums in the Legal vertical package.
- Preserve raw text where parsing fails.
- Keep `model_config = ConfigDict(str_strip_whitespace=True, use_enum_values=True)` consistent with existing import DTOs.

### Phase 2: Normalizer Architecture

Files:

- `om-insights-business-service/adapters/verticals/legal/ecourts_india_adapter.py`

Add focused private methods:

- `_alternate_identifiers(data)`
- `_legal_provisions(data, provider_analysis)`
- `_court_context(data)`
- `_applications(data, archetype)`
- `_process_events(data, archetype)`
- `_notices(data, archetype)`
- `_filed_documents(data, archetype)`
- `_registry_defects(data, archetype)`
- `_criminal_context(data, archetype)`
- `_connected_matters(data, archetype)`
- `_lower_court_context(data, archetype)`
- `_caveats(data, archetype)`
- `_cause_list_entries(raw, params)`
- `_provider_analysis(data)`
- `_provider_transport(raw, request_kind)`
- `_role_hints(data, archetype)`
- `_timeline_compliance_hints(timeline)`
- `_timeline_appearance_hints(timeline)`
- `_timeline_adjournment_hints(timeline)`
- `_monetary_direction_hints(timeline, orders, provider_analysis)`
- `_case_archetype(data)`
- `_quality_report(data, normalized, archetype)`

Do not create a second provider contract version.

### Phase 3: Search And Cause List Normalization

Search should become normalized discovery evidence:

- Results should have stable identity/title/court/status/date fields.
- Facets should be stored under source metadata.
- Search result quality should be lower than Case Detail.
- Search should not create matter truth without Case Detail confirmation.

Cause List should become normalized listing evidence:

- Listing date, court/court no, judge/bench, case identity, internal case number, listing number, purpose, board position, cause-list type/category, pagination, available-date metadata, and source filters.
- It can cross-check readiness and next-date freshness.
- It should not replace Case Detail without review.
- It should classify supplementary, urgent, advance, pronouncement, deletion, fresh, after-notice, and regular listing signals when provider text supports it.
- It must preserve `returnedCount`, `limit`, and `offset`; incomplete pagination can otherwise make a lawyer think today's list was fully scanned.

### Phase 4: Quality Engine

Create a deterministic quality pass after all families are normalized.

Inputs:

- Raw provider response.
- Normalized payload families.
- Archetype classification.
- Request kind/source.

Outputs:

- `quality.archetype`.
- `quality.checks[]`.
- Top-level warnings.
- Per-family applicability/presence.
- Count mismatch diagnostics.
- Conflict diagnostics.
- Registry defect / office report diagnostics.
- Compliance/steps/deadline language hints.
- Appearance/absence/ex parte/personal-appearance hints.
- Adjournment/no-progress diagnostics.
- Monetary direction hints for costs, deposits, security, compensation, and court fee.
- Lower-court context prompts for appeal/revision archetypes.
- Structured legal-provision coverage diagnostics.
- Provider transport diagnostics.
- Role-hint suggestions for import confirmation.
- Limitation-review prompts without legal conclusions.

Rules:

- High-confidence expected missing fields should become warnings.
- High-confidence means evidence-backed: source docs, raw payload shape, fixtures, or approved policy prove the field is applicable for this court/archetype/stage.
- Unknown archetype should avoid noisy false positives.
- Warnings should include `source_ref` or field path when possible.
- Diagnostics must be deterministic and unit-testable.
- Compliance hints should prioritize review, not create obligations.
- Monetary hints should prioritize extraction/review, not create confirmed amounts or deadlines.
- Court shorthand should be preserved and optionally glossary-expanded; unknown abbreviations should not become lawyer-facing conclusions.
- Transport failures should explain inability to check court data, not imply missing legal facts.
- Vakalatnama/power-of-attorney gaps should be readiness prompts when relevant to the user's advocate role, not generic provider failures.

### Phase 5: Import Confirm And Persistence

First implementation target:

- Store rich normalized payload and quality report in import snapshots.
- Persist only the currently business-owned entities that already exist unless a new collection is clearly needed.
- Do not overload `vertical_legal_matters` with every provider field.

Likely persistence:

- Matter core fields remain in `vertical_legal_matters`.
- Timeline remains in `vertical_legal_matter_timeline`.
- Orders remain in current order/PDF flow.
- Applications/processes/connected/caveat/criminal context can initially live in snapshot normalized payload and readiness context.
- Registry defects, role hints, lower-court context, and compliance hints should initially live in the normalized snapshot/readiness context.
- Alternate identifiers, legal provisions, appearance/adjournment hints, monetary-direction hints, and provider transport metadata should initially live in the normalized snapshot/readiness context.
- Add long-lived collections later only when UI/readiness needs durable review state for that family.

### Phase 6: Readiness Context Integration

After backend normalization tests pass:

- Readiness context can consume applications, processes, connected matters, caveats, criminal context, registry defects, lower-court prompts, cause-list matches, and quality warnings.
- Readiness context can also consume legal provisions, alternate identifiers, appearance/absence, adjournment/no-progress reasons, monetary hints, and provider-transport freshness/error state.
- Deterministic readiness should surface high warnings without AI dependency.
- AI augmentation should receive bounded source summaries only after deterministic quality has labeled trust/applicability.
- Compliance-direction hints should be sent to obligation extraction as priority source refs, not shown as confirmed tasks until reviewed.
- Monetary hints and appearance/personal-attendance hints should also be sent as priority source refs for extraction/review, not shown as confirmed obligations.

### Phase 7: UI Exposure

Expose progressively:

1. Source inspection drawer: all quality warnings and key missing expected fields.
2. Matter detail compact panels: IAs, processes, connected matters, criminal/FIR context where applicable.
3. Readiness packet: actionable blockers such as pending IA, unserved summons, missing order, stale next date, conflicting cause list.

Do not make the UI crowded. The UI should show a concise matter readiness view and let the source drawer carry audit detail.

## Test Plan

Add fixture-backed Business Service unit tests before UI work.

Suggested files:

- `tests/verticals/legal/test_provider_normalization_quality.py`
- `tests/verticals/legal/test_ecourts_india_adapter_extended_normalization.py`
- Existing adapter/import tests can be extended if cleaner.

Minimum fixtures:

| Fixture | Must prove |
| --- | --- |
| Active civil suit with next date | No false missing next-date warning. |
| Disposed civil matter | Missing next date is valid; disposal evidence captured. |
| IA-heavy matter | IA records normalized; count consistency checked. |
| Process-heavy matter | Summons/warrant/process events normalized. |
| Criminal FIR matter | FIR/police/offence context expected and captured. |
| Criminal complaint/no FIR | FIR absence is not_applicable or empty_valid. |
| Bail/remand matter | Bail/remand archetype detected; order/next-date checks active. |
| NI 138 matter | NI archetype detected from Acts/case type. |
| Execution matter | Process/enforcement checks active. |
| Caveat matter | Caveat fields expected and normalized. |
| Linked/transfer matter | Connected and earlier-court records normalized. |
| Cause-list conflict | Conflict warning when listing date differs from Case Detail. |
| Search-only result | Discovery trust lower than Case Detail; no authoritative matter truth. |
| Generic garbage fields | NA/UNKNOWN/0 placeholders stripped and warned. |
| Count mismatch | `iaCount`/`orderCount`/`hearingCount` mismatch produces diagnostics. |
| Provider AI present | Quarantined as review-required. |
| Registry defect / office report | Defect fields normalized; active matter with uncured defect gets high readiness warning. |
| Timeline compliance language | `has_compliance_direction` or related hint set; no confirmed obligation created by regex alone. |
| Appeal/revision without lower-court context | Medium readiness prompt created; import still succeeds. |
| Mixed Indian date formats | ISO, `YYYY-MM-DD`, `DD-MM-YYYY`, `DD/MM/YYYY`, and `DD.MM.YYYY` parsed consistently; raw preserved on failure. |
| Representation selection import | Exact party options exposed for confirmation; optional side hints stay advisory and no party is auto-assigned. |
| Case-level stay vs order-level stay | Stay of proceedings can affect lifecycle; stay on execution/interim injunction stays as order-level signal. |
| Vakalatnama prompt | Missing/defective Vakalatnama becomes readiness prompt when relevant, not provider failure. |
| Cause-list type | Supplementary, urgent, advance, pronouncement, deletion, fresh, after-notice, and regular categories affect priority. |
| Limitation review prompt | Copy says review may be needed; no "expired", "time-barred", or "within limitation" conclusion. |
| Multi-script party names | Original script and transliteration preserved; dedupe is exact-match only. |
| Structured legal provisions | Raw Acts/sections preserved; structured act/section/rule fields populated when safely parseable. |
| IPC/BNS mixed-era provisions | Raw statute era preserved; no automatic IPC-to-BNS or CrPC-to-BNSS conversion. |
| Alternate identifiers | Diary number, internal case number, old/new/transferred case numbers preserved without replacing primary identity. |
| Timeline appearance/absence | Petitioner/respondent/counsel appearance text and ex parte/personal-appearance hints preserved. |
| Adjournment/no-progress reason | Judge-on-leave, counsel-request, no-steps, unserved process, or awaited-record hints normalized. |
| Monetary direction hint | Costs/deposit/security/compensation/court-fee text flagged for review, no confirmed amount/task by regex. |
| Subordinate court primitive | `subordinateCourt` normalized along with earlier-court/transfer context. |
| LCR/TCR/R&P awaited | Lower-court-record status becomes readiness prompt for appeal/revision workflows. |
| Cause-list pagination | `returnedCount`, `limit`, `offset`, listing number, internal case number, and array judge/case-number shape preserved. |
| Provider transport error | Auth/rate/credit/subscription/provider errors remain operational state, not court status. |

Verification command after implementation:

```bash
cd om-insights-business-service
python -m pytest tests/verticals/legal -q
```

Also run the broader Business Service test command required by the playbook for any production code change.

## Implementation Guardrails

- Do not add legal-specific fields to agnostic Business core models.
- Do not create a v2 provider contract for pre-prod data.
- Do not add normalized fields, mandatory checks, or missing-field warnings without evidence from raw payloads, current fixtures/code, official docs, or approved product policy.
- Do not let Search overwrite Case Detail facts.
- Do not let Cause List overwrite Case Detail facts without review.
- Do not let provider AI become trusted legal fact.
- Do not auto-overwrite lawyer-owned matter labels or role decisions.
- Do not infer legal advice from statute/case type; produce review prompts only.
- Do not produce limitation conclusions; only produce lawyer-review prompts with source dates.
- Do not auto-create obligations from timeline compliance hints; use them to prioritize later extraction/review.
- Do not auto-create obligations, payment tasks, or deadlines from monetary hints; preserve source text for review.
- Do not auto-assign representation from party position; side hints are suggestions only, and exact represented parties must come from Business Service-validated `representation_context`.
- Do not transliterate, normalize, or fuzzy-dedupe Indian names across scripts; preserve original strings.
- Do not auto-convert old and new criminal statute families; preserve IPC/BNS, CrPC/BNSS, and Evidence/BSA exactly as sourced unless a reviewed mapping is approved.
- Do not expand court abbreviations or shorthand into business conclusions unless a reviewed source glossary supports it.
- Do not treat provider transport/billing/rate/auth errors as court status or missing court facts.
- Do not collapse order-level/interim stay into matter lifecycle stay without case-level stay evidence.
- Do not fail import because an optional provider field is absent.
- Do not hide warnings just because import succeeded.
- Store provider AI analysis when present, but only as review-required evidence.
- Do not normalize unknown fields by dropping them silently if they appear legally meaningful; add them to source-only diagnostics until modeled.
- Do not send assumed facts to LLMs; send raw/source-linked evidence, applicability, presence, trust state, and warnings.

## Open Review Questions

These should be decided before implementation or during the first code review:

1. Should applications/processes/connected matters get long-lived collections immediately, or stay snapshot/readiness-only for the first implementation?
2. Should cause-list normalization be part of this same pass, or immediately after Case Detail normalization?
3. Should provider `caseAiAnalysis` be stored in normalized payload when present, or ignored until Order AI policy is explicitly approved?
4. What is the first UI surface after backend tests: source drawer only, or a compact matter-detail evidence strip?
5. Should sensitive-case detection be basic keyword-based first, or wait for explicit privacy classification?
6. Should court shorthand expansion ship with a reviewed glossary, or preserve raw shorthand only in the first pass?

Recommended answers for this implementation plan:

| Question | Recommendation | Why |
| --- | --- | --- |
| Long-lived collections | Snapshot/readiness-only first. Add collections when UI needs durable review state. | Keeps first pass lean while preserving all normalized evidence. IAs are the likeliest first durable collection once review workflows need lifecycle state. |
| Cause List timing | Implement after Case Detail normalization unless the Case Detail diff stays small. | Case Detail is the stronger source and the core import contract. Cause List is important but should not delay the quality foundation. |
| Provider AI | Store in normalized payload when present with `provider_ai_needs_review` or equivalent review-required marker. | It is useful context, but cannot become provider truth or lawyer-verified fact. |
| First UI surface | Source inspection drawer first. | Lowest-risk way to expose quality warnings, source paths, and missing expected fields without crowding matter detail. |
| Sensitive-case detection | Basic keyword-based first, then evolve. | Family, matrimonial, domestic violence, juvenile, POCSO, sexual-offence, adoption, custody, sealed, mental-health, HIV, POSH, and in-camera hints are enough to start privacy-sensitive handling without over-building a classifier. |
| Court shorthand expansion | Preserve raw shorthand first; add reviewed glossary only after fixtures. | `FP`, `CN`, `CE`, and similar codes vary by court/context. Incorrect expansion is worse than showing raw source text with a review hint. |

## Recommended Approval Scope

Approve this scope for the first implementation pass:

- Enhance existing models and adapter normalization for Case Detail.
- Add archetype classifier and quality diagnostics.
- Normalize IA, process, criminal, caveat, connected/transfer, lower-court context, registry defects/office reports, category, enum labels, provider analysis metadata, and count/freshness checks.
- Add quality hints for compliance/steps/deadline language, appearance/absence/personal-appearance signals, adjournment/no-progress reasons, monetary directions, Vakalatnama/power-of-attorney readiness, case-level versus order-level stay, limitation-review prompts, and cause-list category priority.
- Add structured legal provisions, alternate identifiers, subordinate-court primitive support, lower-court-record status, cause-list pagination metadata, and provider-transport diagnostics.
- Add Indian date-format parsing and original-script preservation guardrails.
- Add source-backed party option and side-hint suggestions for import confirmation without auto-assigning client/opponent representation.
- Add tests for the matrix above.
- Keep Search/Cause List normalization in the same design, but implement after Case Detail if the diff becomes too large.
- Keep UI unchanged until backend quality tests pass.

## Changelog

| Date | What changed | Why |
| --- | --- | --- |
| 2026-05-16 | Added the Evidence Gate and Non-Invention Standard, plus guardrails requiring every field, quality check, and warning to be backed by provider/raw/docs/fixture/approved policy evidence. | The normalized JSON will feed LLM summaries and next-step reasoning, so hallucinated assumptions or false-negative checks would directly damage product trust. |
| 2026-05-16 | Added second-pass trust primitives: structured legal provisions, alternate identifiers, appearance/absence hints, adjournment/no-progress reasons, monetary-direction hints, subordinate-court raw primitive, lower-court-record status, cause-list pagination metadata, provider-transport diagnostics, additional archetypes, and sharper implementation/test guardrails. | Review against current adapter/tests, provider docs, eCourts/Supreme Court/NJDG surfaces, and filing practice showed these are high-value for Indian lawyer trust without requiring over-engineered per-statute schemas. |
| 2026-05-15 | Incorporated engineering review gaps: registry defects, compliance hints, lower-court context, Indian date formats, role hints, stay nuance, Vakalatnama prompts, limitation boundaries, transliteration guardrails, cause-list type significance, and recommended review decisions. | The contract should capture high-value Indian litigation readiness signals without turning deterministic normalization into legal advice or noisy over-engineering. |
| 2026-05-15 | Created review draft for Legal provider normalization contract, quality matrix, research anchors, and implementation plan. | OmInsights Legal needs an applicability-aware evidence contract before expanding provider normalization. |
