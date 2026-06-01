# Legal Vertical Matter Readiness Strategy

Status: product strategy, validation thesis, and phased implementation roadmap
Version: 2.5
Last updated: 2026-05-12
Audience: OmInsights product, engineering, and AI agents
Scope: Legal vertical depth across OmInsights UI, Business Service, Context Engine, MCP tools, document processing, and third-party court-data adapters

This document is not a playbook or LLD. It captures the current product thesis after market research. Architecture laws remain in:

- `.ai-playbooks/ui-vertical-depth-lld.md`
- `.ai-playbooks/bs-vertical-depth-lld.md`
- `.ai-playbooks/ui-agnostic-shell-lld.md`
- `.ai-playbooks/bs-playbook.md`

Current implementation snapshot, 2026-05-12:

- Layer 1 Court Truth and the source-backed lifecycle guardrails are built locally.
- Layer 2 linked-order obligation extraction is built for the narrow golden path through BS -> CE -> MCP with raw structured output, schema enforcement, document scope isolation, idempotency, BS validation, provenance, and lawyer review.
- Obligation Intelligence V1 is active on the same extraction call: bounded timeline context, party-role guidance, optional advisory judgment fields, disposition-fact rejection, short `lawyer_action` headlines, and urgency-first obligation cards.
- Readiness Augmentation V1 is built locally as deterministic-first packet generation plus three source-scoped AI sections. The Preparation tab is now a brief-first confidence page with collapsed audit detail and WhatsApp-ready copy.
- The configured MCP tool catalog has been reseeded from `.env` and the local MCP cache invalidated. Separate deployed MCP runtimes still need cache/process refresh and browser QA before release.

## 1. Executive Thesis

OmInsights should not build another generic legal case tracker, eCourts sync tool, or AI drafting assistant.

The strongest wedge is:

> OmInsights turns every legal matter into a verified, source-linked readiness workspace that tells the lawyer what changed, what is pending, what is missing, what must be done next, and what can safely be drafted from the matter's own record.

The moat is not CNR import. CNR import is a required input primitive. The moat is the compounding private matter memory built from:

- court data and cause-list/order signals;
- uploaded pleadings, evidence, notices, drafts, correspondence, and prior orders;
- lawyer notes and post-hearing updates;
- extracted obligations, deadlines, contradictions, missing documents, and client questions;
- source-linked AI outputs with review gates.

Competitors increasingly claim eCourts sync, hearing prep packets, order summaries, reminders, client updates, and AI drafting. OmInsights must therefore avoid a shallow "hearing readiness packet" copy. The durable product should be a **Matter Readiness Graph**, **Verified Obligation Ledger**, and **Change Intelligence Surface** that turns public court signals plus private case files into accountable next actions.

The moat is strongest when OmInsights owns the full obligation lifecycle:

```text
Court order -> direction extracted -> task created -> owner assigned ->
proof document linked -> verified before hearing -> reported to client
```

This is deeper than tracking hearing dates. It is the operational memory of whether the lawyer actually complied with court directions across hearings. That compliance history is what makes the product sticky and defensible.

The trust promise should be explicit:

```text
Know what changed, what's pending, and what's missing before you walk into court.
```

The practical product voice should feel like a smart court clerk, not an AI operating system:

```text
Last checked: 2 hours ago. No changes.
Court directed reply filing by 15-May. No proof document linked.
Hearing happened today. eCourts is not updated yet. Your note is the latest record.
```

The next build work should be treated as readiness inputs, not standalone features:

```text
Check updates -> document roles -> proof links -> hearing notes -> readiness packet
```

Each input must make the packet more trustworthy without making the first product harder to explain.

### 1.1 Current Truth Versus Future Upside

The legal vertical must be judged against what OmInsights can actually support today, not against the full future agentic platform vision.

Already real in OmInsights:

- owner/admin portal;
- Business Service for auth, businesses, documents, projects, KB, tool catalog, custom tools, and query proxy;
- Context Engine for memory, KB application, prompt assembly, tool orchestration, and LLM calls;
- MCP Server for tool execution and document search;
- file processing for parsing, chunking, embeddings, and retrieval;
- Ask AI, document chat, session memory, long-term memory, KB support, and multi-vertical prompting;
- legal vertical mounted inside the existing My Business Shell at `/my/business/vertical/legal`;
- CNR import preview and confirm-save backed by eCourtsIndia;
- raw provider snapshot storage with 90-day TTL;
- normalized matter, timeline, obligation-review, and change-signal persistence;
- matter list change badges and changed-matters-first behavior;
- matter detail overview, timeline, obligations, document linking, and import evidence drawer;
- visible trust states and lightweight field-level source labels in the import evidence drawer;
- manual provider refresh with change detection and duplicate-signal protection;
- document role tagging for matter-linked documents;
- obligation proof-document linking;
- post-hearing quick capture;
- deterministic pre-hearing readiness packet surface that does not require CE/MCP or LLM calls;
- Business Mode foundation with plan-aware access, usage, and entitlement guardrails;
- local/test-mode payment architecture foundation.

Not yet real as a legal product:

- CE-backed order direction extraction from linked uploaded order PDFs;
- source-grounded CE/MCP augmentation for hearing briefs and AI packet sections;
- verified obligation ledger with full edit history and deeper audit trail;
- daily matter desk beyond matter-list change badges;
- drafting from verified matter facts;
- workflow engine or multi-step agentic orchestration as production behavior;
- real eCourts provider certification against current live provider behavior;
- real Razorpay test-mode checkout and signed webhook E2E;
- copy/export, full team RBAC, production beta ops, and live-money readiness.

Therefore, the first legal product must be built as a narrow workflow on top of the live primitives, not as a promise that the future workflow engine already exists.

### 1.2 Brutal Strategic Assessment

Current recommendation: **Iterate**.

The idea is worth pursuing, but it is not yet proven. It is promising because it targets a repeated, high-anxiety professional job: preparing a litigation matter safely before the next hearing. It is fragile because Indian legal tech is crowded, lawyers are skeptical of AI, SMB willingness to pay is uneven, and the current product is still closer to an AI workbench than a legal workflow system.

Validator score as of 2026-05-07:

| Category | Score | Reason |
|----------|-------|--------|
| Market opportunity | 7/10 | Large, enduring, document-heavy market with massive court volume, but the realistic paid wedge is much smaller than "all lawyers." |
| Problem intensity | 7/10 | Hearing prep, missed directions, stale court data, and missing documents are real pains. Generic document chat is not enough. |
| Monetization potential | 6/10 | Solo and small-firm pricing can work if the product catches real risk or saves hearing-prep time, but Indian SMB SaaS is price-sensitive and trust-heavy. |
| Competitive positioning | 6/10 | Architecture is stronger than a wrapper, but surface features are already claimed by competitors. Defensibility depends on reviewed matter memory and obligation history. |
| Founder fit | 7/10 | Execution velocity, architecture depth, and willingness to narrow into matter readiness are credible. Legal workflow intimacy, distribution, and paid pilot proof are still missing. |

Overall: **33/50**.

Interpretation:

- This is not a "drop everything and scale" business yet.
- This is not a reason to abandon.
- The next proof must be behavioral: lawyers importing real matters, trusting the readiness output, and returning before hearings without being pushed.

### 1.3 Strategic Lenses

Pickaxe versus gold mine:

- OmInsights should be a pickaxe: it sells leverage to lawyers and firms.
- It must not become a services agency that cleans documents and configures workflows manually for each chamber.

Monopoly of one:

- The possible monopoly is not "AI for Indian law."
- The possible monopoly is "the most trusted readiness and obligation memory for this lawyer's active matters."

10x better or not:

- CNR import is not 10x.
- AI summaries are not 10x.
- A source-linked readiness packet that catches a missed court direction before hearing can be 10x.

Hair-on-fire urgency:

- Research and drafting are often important but intermittent.
- Next-hearing preparation is recurring, deadline-driven, and reputation-sensitive.

Wedge versus platform:

- The first wedge is litigation matter readiness.
- The platform only becomes credible after the wedge produces repeat use.

System of record versus system of intelligence:

- Competing directly as the system of record is hard because lawyers already use diaries, WhatsApp, folders, Excel, assistants, and memory.
- OmInsights should start as the system of intelligence layered over court data and private matter files.

Workflow embed versus feature add-on:

- If the product lives only in Ask AI, it is a feature.
- If the lawyer opens it before hearings to clear pending directions and missing documents, it becomes workflow.

Horizontal AI wrapper risk:

- Generic LLM tools can summarize PDFs and draft text.
- OmInsights survives only by owning matter context, source maps, trust states, and lawyer review decisions.

### 1.4 Initial ICP And Wedge Discipline

Do not target "Indian lawyers" broadly.

First ICP:

- litigation-heavy solo advocates and 2-5 lawyer chambers;
- 25-200 active matters;
- frequent district court, High Court, consumer, NCLT, Section 138, civil recovery, property, family, bail, or writ work;
- already using eCourts, PDFs, WhatsApp, local folders, Excel/diary, and junior/assistant follow-up;
- feels pain around hearing prep, missed directions, stale order uploads, client updates, and document readiness.

Avoid as first ICP:

- Tier-1 corporate law firms with procurement-heavy enterprise cycles;
- lawyers with very low active matter volume;
- pure legal research users who only want a better Indian Kanoon;
- litigants/end clients;
- CAs and consultants for this legal wedge.

First product promise:

```text
Paste CNR.
Link key documents.
Know what changed and what is unready before the next hearing.
```

Everything else is secondary until this loop retains.

### 1.5 Future-Agent Business Validation Rules

Future agents must treat this document as a product-validation strategy, not permission to build every legal feature.

Default stance:

- evaluate OmInsights on current actual product behavior, not future workflow-engine ambition;
- keep the recommendation at **Iterate** until real paid retention exists;
- treat legal matter readiness as the first wedge and the rest of the platform as enabling infrastructure;
- label CE/MCP/agentic behavior as future upside unless it is implemented, tested, and source-grounded in the current product;
- do not use "AI legal OS" language unless the workflow is already repeatedly used by lawyers.

Build only when the work strengthens at least one of these proof points:

- time from first CNR to useful populated matter;
- source inspectability and lawyer trust;
- reviewed obligation quality;
- proof-document linkage;
- refresh/change signal usefulness;
- readiness packet usefulness before an actual hearing;
- repeat usage across multiple hearings;
- willingness to pay for matter readiness.

Do not prioritize work that mainly improves:

- generic dashboards;
- broad legal research;
- generic drafting;
- WhatsApp/client automation;
- multi-vertical expansion;
- judge analytics;
- full workflow runtime infrastructure;
- abstract AI-agent orchestration.

Those may become useful later. They do not prove the wedge.

Minimum "wow" standard:

```text
It caught that the court directed a reply filing and I had not linked proof yet.
It showed what changed since I last looked.
It said cannot determine instead of inventing confidence.
```

Minimum paid-beta validation standard:

- at least 5 active litigation lawyers;
- at least 50 real matters imported;
- at least 10 real upcoming hearings tested;
- at least 5 readiness packets that save time, catch risk, or improve client/team communication;
- at least 2 paid users, paid beta commitments, or serious signed LOIs.

If these signals do not appear, the product is still a strong demo, not a validated business.

## 2. Research Basis

Research was conducted across Indian legal practice products, court-data APIs, lawyer pain discussions, official eCourts surfaces, legal AI trust sources, and matter lifecycle management references.

Key source clusters:

- Court data and APIs: [eCourtsIndia API docs](https://ecourtsindia.com/api/docs), [Surepass CNR Search](https://surepass.io/ecourt-cnr-search-api/), [LegalKart API](https://www.legalkart.com/api-services), [Kleopatra Courts API](https://court-api.kleopatra.io/), [LegalIntelli](https://legalintelli.in/).
- Practice platforms and competitors: [OpenKanoon](https://www.openkanoon.com/), [CourtNetra](https://www.courtnetra.com/), [VakilDesk](https://vakildesk.cloud/), [NyayKavach](https://nyaykavach.com/), [Nowlez eCourts](https://www.nowlez.com/features/ecourts), [LegalFlow](https://legalflow.ltd/), [Vertex Legal](https://vertex.legal/), [Case Bench](https://legaldiary.in/), [LawCentral](https://lawcentral.ai/), [Vaadhan](https://vaadhan.com/), [Order.law](https://order.law/features/case-management).
- Follow-up competitor validation: [CourtNetra](https://www.courtnetra.com/) publicly claims AI case briefs, compliance deadlines, and WhatsApp-ready updates across Indian courts; [Nowlez](https://www.nowlez.com/) publicly claims case management, real-time eCourts sync, AI legal research, AI drafting with MS Word, alerts, and collaboration; [Vertex Legal](https://vertex.legal/) publicly claims CNR-based eCourts import/sync and case management. These claims make plain hearing prep, alerts, and CNR sync insufficient as a moat.
- May 2026 product-risk validation: the official [eCourts portal](https://ecourts.gov.in/) exposes cause lists, case status, orders/judgments, and CNR-based SMS status as public infrastructure; [LegalIntelli](https://legalintelli.in/) publicly markets WhatsApp alerts for hearing-date changes, new orders, and status updates across Indian courts. This confirms that court monitoring is commodity. OmInsights differentiation must come from reviewed obligations, proof links, coverage visibility, and matter-scoped memory.
- Lawyer pain signals: Reddit discussions on manual eCourts tracking, daily cause lists, case status/date confusion, order upload delays, document chaos, and tool adoption friction, including [Indian lawyers overwhelmed by eCourts](https://www.reddit.com/r/Indianlaw/comments/1od0hwk/indian_lawyers_what_practice_management_software/), [daily cause-list workflow](https://www.reddit.com/r/Indianlaw/comments/1re7w61/indian_litigators_i_built_a_tool_to_manage_cause/), [eCourts CAPTCHA/portal pain](https://www.reddit.com/r/Indianlaw/comments/1qdnsz5/annoying_captchas_on_ecourts_websites/), [online status trust checklist](https://www.reddit.com/r/IndiaLaw/comments/1quv65k/my_checklist_before_i_trust_any_online_casestatus/), and [order upload uncertainty](https://www.reddit.com/r/LegalAdviceIndia/comments/1ktfsgp/how_long_after_the_hearing_should_i_wait_to_get/).
- Official/public infrastructure signals: [eCourt India Services](https://ecourts.gov.in/index.php), eCourts Services app guides, and public commentary that eCourts data can expose case status, cause lists, orders, CNR search, hearing history, and next dates, but not usually full pleadings.
- AI trust and verification: [Stanford/RegLab legal RAG hallucination paper](https://law.stanford.edu/wp-content/uploads/2024/05/Legal_RAG_Hallucinations.pdf), [AP on fake AI legal citations](https://apnews.com/article/777ace9cc34aa0e56398fd47a1d6b420), [AP on UK judicial warning](https://apnews.com/article/46013a78d78dc869bdfd6b42579411cb), [Lawbot Express](https://lawbotexpress.com/), [Lawsome](https://www.lawsome.ai/), [Veritect](https://veritect.ai/).
- Document/OCR/language pain: [Veritect OCR/translation](https://veritect.ai/solutions/ocr-translation/), [Lekhak legal OCR](https://lekhak.app/vi/legal), [Anuvaad](https://en.wikipedia.org/wiki/Anuvaad_%28Document_Translation_Platform%29), and Reddit discussions on old/regional/handwritten legal documents.
- Matter lifecycle references: [Checkbox matter lifecycle guide](https://www.checkbox.ai/matter-management/matter-lifecycle-management-a-complete-guide-for-legal-teams), [LawVu matter engagement](https://help.lawvu.com/en/articles/5102295-law-firms-article-2-engage-with-clients-on-matters-in-lawvu), [LegalBoards workflow note](https://legalboards.com/resources/blog/law-firm-workflows/), and conflict/intake workflow discussions.
- Data protection and trust backdrop: India DPDP Act / DPDP Rules commentary and professional-services privacy analysis. Legal matter files contain personal data, privileged material, and sensitive client facts, so pilot readiness must include privacy notice, consent/authority, retention, deletion, access controls, audit logs, breach-response process, and vendor-data boundaries.

### 2.1 Research Caveat

Competitor websites and public claims are not proof of adoption. They are proof that positioning is crowded.

Use market research for direction, not certainty. Use beta pilots for truth.

The validation standard is not "can we build this?" The validation standard is:

```text
Will lawyers trust it with real active matters, return before hearings, and pay after the novelty wears off?
```

## 3. Lawyer Lifecycle: What Actually Happens

Indian litigation work is a repeated loop, not a linear CRM funnel.

### 3.1 Intake And Matter Opening

Typical work:

- receive client call, WhatsApp message, referral, notice, summon, FIR/order/case papers;
- identify parties, court/forum, jurisdiction, limitation risk, matter type, urgency;
- run an informal or formal conflict check;
- create engagement/vakalatnama/authority documents;
- collect the first document bundle.

Pain:

- facts are scattered across calls, WhatsApp, PDFs, old files, and client memory;
- small firms may not run proper conflict checks;
- matter setup is duplicated manually across diary, folders, calendar, and billing notes;
- limitation risk is often known by the lawyer but not systematically captured.

What competitors mostly solve:

- generic matter setup, client management, reminders, document vault, sometimes CNR import.

What remains under-solved:

- intake-to-readiness conversion: "based on these documents and the proposed proceeding, what are the first missing facts, limitation risks, jurisdiction issues, client questions, and documents required?"

### 3.2 Case Import And Court Record Construction

Typical work:

- enter CNR/case number into eCourts/High Court/Supreme Court/tribunal portals;
- collect case title, parties, court, case type, next date, stage, orders, hearing history;
- maintain private copies of orders and pleadings.

Pain:

- court data is fragmented across portals and inconsistent identifiers;
- eCourts may lag or be incomplete;
- orders may not be uploaded, or may upload after delay;
- full pleadings are usually not available by CNR alone;
- lawyers still need their own file, not only the public court record.

What competitors solve:

- CNR import, eCourts sync, order download, cause-list watch, alerts.

What remains under-solved:

- reconciliation between public court data and private chamber truth: "the portal says X, the order sheet says Y, the lawyer note says Z; which is verified, stale, missing, or conflicting?"

### 3.3 Pre-Hearing Preparation

Typical work:

- check tomorrow's cause list and board position;
- read last order and previous hearing notes;
- check court directions and compliance status;
- inspect what opponent filed;
- review pleadings, annexures, evidence, prior drafts;
- prepare submissions, documents to carry, and client questions.

Pain:

- preparation requires switching across eCourts, PDF orders, local folders, WhatsApp, notes, old Word drafts, research databases, and memory;
- junior associates often assemble the brief manually;
- missing one direction or document can embarrass counsel or harm the client;
- AI summaries without source links are not trusted.

What competitors solve:

- many now claim "hearing prep packets", "AI case briefs", and "order-to-action".

What remains under-solved:

- readiness as a scored, inspectable checklist tied to sources and review status:
  - which order directed what;
  - which task proves compliance;
  - which document supports the argument;
  - what is still unverified;
  - what is missing from the file;
  - what must be asked before court.

### 3.4 Hearing Day

Typical work:

- track board movement;
- appear or coordinate with counsel/junior;
- answer judge/counsel questions about prior orders, connected matters, filings, and compliance;
- capture oral directions and next date;
- tell client what happened.

Pain:

- lawyers cannot rely fully on portal data while standing in court;
- live updates happen via WhatsApp, calls, and handwritten notes;
- post-hearing capture is often delayed or lost;
- next actions are not assigned immediately.

What competitors solve:

- daily docket, WhatsApp updates, board/cause list monitoring, client update drafts.

What remains under-solved:

- fast post-hearing capture that updates the verified matter graph:
  - what happened;
  - what was ordered;
  - who owns the next action;
  - what evidence/source confirms it;
  - what changed from prior readiness plan.

### 3.5 Post-Hearing Order, Compliance, And Filing

Typical work:

- wait for order upload or obtain order sheet/certified copy;
- extract directions, deadlines, compliance obligations, next date;
- file affidavits/replies/applications or serve notice;
- update client and team.

Pain:

- order uploads can lag 24-72 hours or be missing;
- directions get buried in long orders;
- compliance deadline tracking is fragile;
- clients ask for status before the lawyer has prepared a clean explanation.

What competitors solve:

- order parsing, deadline extraction, calendar sync, client updates.

What remains under-solved:

- obligation lifecycle governance:
  - direction extracted from order;
  - assigned to owner;
  - linked to document/filed proof;
  - verified before hearing;
  - converted to client-safe update;
  - retained as institutional memory.

### 3.6 Drafting, Research, And Strategy

Typical work:

- search precedents, old firm drafts, statutes, prior pleadings;
- draft notices, replies, applications, written submissions, affidavits;
- verify citations and court formats.

Pain:

- Indian legal research/drafting market is crowded;
- citation hallucination is high-risk;
- generic AI produces plausible but unsafe text;
- lawyers need source-first drafting from their facts and real authorities.

What competitors solve:

- AI research, citation-backed answers, drafting templates, Word add-ins.

What remains under-solved:

- matter-specific drafting gate:
  - use only verified facts from the matter graph unless marked as assumption;
  - cite only verified authorities;
  - identify fact gaps before generating final draft;
  - produce a review checklist alongside the draft.

### 3.7 Client Communication And Closure

Typical work:

- send hearing updates, next date, what client must do, fee/payment status;
- close or archive disposed matters;
- reuse learnings and documents later.

Pain:

- clients call repeatedly because status is opaque;
- updates are often either too legalistic or too vague;
- matter learnings are lost when juniors leave or folders move.

What competitors solve:

- client portals, WhatsApp updates, billing, dashboards.

What remains under-solved:

- controlled client communication from verified sources:
  - what can safely be shared;
  - what is privileged/internal;
  - what is still unverified;
  - what client must provide before the next date.

## 4. Market Map: What Others Are Solving

### 4.1 Court-Data And Tracking Providers

- eCourtsIndia: broad API and portal: case detail, orders, order AI summaries, refresh, bulk refresh, cause lists, court structure, lawyer/litigant/judge data.
- Surepass: CNR and eCourts search endpoints useful for KYC/case verification and matter import proof.
- LegalKart: keyword search plus CNR full case report, district/HC/SC, order links, visible low per-hit pricing claims.
- LegalIntelli: WhatsApp/email monitoring, instant alerts, portfolio tracking.
- CourtNetra: court signals converted into diaries, briefs, tasks, and client updates.
- Kleopatra: broad court API claims, likely useful to evaluate but maturity must be tested.

Conclusion:

- Court-data access is not the moat. It is a provider layer.
- OmInsights must keep a provider-neutral adapter and normalize responses into its own matter graph.

### 4.2 Practice Management And Case Tracking

- Peshi, CaseLog, Case Bench, Vertex, FirmGrid, Votum, Order.law, LegalDesk, LegalDreams, Nowlez, LawCentral, Vaadhan.
- Common claims: matter management, CNR import, reminders, documents, timeline, team tasks, billing, client portal, daily cause list, eCourts sync.

Conclusion:

- Generic matter management is crowded.
- Competing as a "better legal CRM" is weak.

### 4.3 Hearing Prep And Litigation Operations

- OpenKanoon, CourtNetra, VakilDesk, NyayKavach, LegalFlow, Vaadhan, LawCentral.
- Common claims: pre-hearing briefs, order-to-actions, compliance deadlines, client updates, cause-list monitoring, AI agents.

Conclusion:

- "Hearing prep packet" is no longer unique.
- OmInsights must build a more auditable readiness system, not a one-shot generated packet.

### 4.4 AI Research And Drafting

- Law Sarathi, LawCopilot, Lexamplify, Jurisprint, Indian Kanoon API, AnrakLegal, SooperKanoon, Vaquill, CaseMine, Veritect, Lawsome, Nyaya.ai.
- Common claims: Indian law research, citation verification, drafting, document analysis, zero hallucination, Word/PDF exports.

Conclusion:

- Research/drafting is crowded and trust-sensitive.
- OmInsights should use research/drafting as a matter-bound workflow, not as the first standalone product.

### 4.5 Document/OCR/Translation

- Veritect, Lekhak, Law Sarathi, Anuvaad, Bharat Intelligence and others address OCR, regional languages, handwriting, translation.

Conclusion:

- OCR/translation may become a differentiator for district-court and evidence-heavy practice, but should not be the first wedge unless user files demand it.

### 4.6 Provider Capabilities Already Available

Live Phase 0 backend proof confirmed that eCourtsIndia and Indian Kanoon are useful as provider layers, not as the moat itself.

eCourtsIndia can be leveraged for court lifecycle data:

- CNR case detail: parties, court, status, case type, filing/registration details, hearing history, next date, orders, and related metadata.
- Case search: broad court-record search with filters such as party, advocate, judge, court code, case type, dates, and status.
- Orders: order metadata is available from case detail. Default analysis should use lawyer-uploaded order PDFs through OmInsights File Processing; eCourtsIndia Order + AI is paid/provider-owned and reserved for explicit premium/proof use.
- Refresh: case refresh exists as an async provider operation for checking latest court status.
- Cause list and court structure: useful later for daily board/cause-list workflows and court-selector UX.
- Practical learning: useful data may be nested under `data.courtCaseData`; hearing history can appear under multiple keys; orders can be split across `judgmentOrders`, `interimOrders`, and `files.files`.

Effective OmInsights use:

- CNR import preview.
- Matter timeline seeding.
- Order list seeding.
- Change signals like next date seen, new orders seen, status/stage changed, listed on cause list.
- Later: low-cost manual refresh and carefully priced background refresh.

Indian Kanoon can be leveraged for legal research and authority context:

- Search: legal authority search over Indian judgments and legal materials.
- Document fetch: full HTML body for a judgment/authority.
- Fragments: query-specific snippets from a document.
- Citation metadata: document citations and cited-by style relationships when available.
- Practical learning: current live API calls succeeded with `POST`; document citations may arrive as `cites`/`citedby`.

Effective OmInsights use:

- Matter-scoped Ask AI authority lookup.
- Citation candidate support.
- Research snippets attached to a matter, not generic research as the core product.
- Later: citation verification workflows and drafting support grounded in fetched authorities.

Provider boundary:

- eCourtsIndia should feed the **Matter Readiness Graph** with court lifecycle truth.
- Indian Kanoon should feed **matter-scoped research and citation support**.
- Neither provider should own OmInsights workflow state. OmInsights owns normalized matter drafts, timeline events, change signals, reviewed obligations, and trust states.

## 5. The Real Gap

Competitors increasingly solve pieces of the daily workflow. The still-open product gap is:

> A trusted matter operating record that reconciles court signals, private documents, lawyer notes, tasks, deadlines, client needs, and AI outputs into a source-linked readiness and action system.

This is different from:

- a case tracker;
- a document vault;
- a reminder app;
- an AI drafting chatbot;
- a court-data API wrapper;
- a client portal.

The product object is not merely `LegalMatter`. The product object is:

```text
Matter Readiness Graph
  public court signals
  private case documents
  lawyer notes
  extracted issues
  obligations and deadlines
  filed/compliance proofs
  missing evidence/facts
  client questions
  verified research authorities
  generated drafts
  human review decisions
```

And the operational surface is:

```text
Verified Action Ledger
  what changed
  source
  confidence
  owner
  due date
  evidence/proof
  review status
  client-safe summary
```

The real lock-in object is the obligation lifecycle, not the imported case profile:

```text
Verified Obligation Ledger
  court direction
  extracted meaning
  responsible party
  owner in chamber
  due date or next-hearing dependency
  proof required
  proof linked
  verification state
  hearing/client reporting state
```

The daily habit object is the change signal:

```text
Matter Change Signal
  new order uploaded
  next date changed
  cause list appearance
  stage changed
  party/counsel/court metadata changed
  conflicting source found
  unreviewed obligation detected
```

If the first screen only shows matters sorted by next date, OmInsights behaves like a filing cabinet. If the first screen shows "what changed since you last checked," it becomes a morning operating surface.

Every AI-derived object must carry a visible trust state:

```text
verified
ai_extracted_needs_review
cannot_determine
conflicting_sources
manual
```

This is counterintuitively a moat. Competitors tend to present generated outputs as complete. OmInsights should show uncertainty when the record is incomplete, ambiguous, or conflicting.

## 6. Moat Hypothesis

The moat should compound along five axes.

### 6.1 Private Matter Memory

Court-data providers can sell CNR details to everyone. They cannot know the lawyer's own pleadings, exhibits, drafts, hearing notes, client instructions, and preferred strategy unless the lawyer stores work in their system.

OmInsights already has document upload, projects, document search, KB, query proxy, and vertical matter linking. That makes private matter memory a natural moat.

### 6.2 Source-Linked Readiness

Lawyers distrust AI when it produces confident text without proof. Readiness outputs must be inspectable:

- each task links to an order paragraph, hearing note, document, or manual instruction;
- each draft fact is either sourced or marked as assumption;
- each citation resolves to a real authority;
- each client update excludes privileged/internal content unless reviewed.

### 6.3 Workflow-Specific AI, Not Generic Chat

Generic "Ask AI" is useful, but the moat is workflow intelligence:

- Prepare for next hearing.
- Extract order directions.
- Check compliance.
- Build missing document list.
- Draft client update.
- Draft hearing note.
- Verify filing readiness.

These workflows can be tools or structured operations over the matter graph.

### 6.4 Provider-Neutral Court Data

Surepass, eCourtsIndia, LegalKart, and others may change pricing, coverage, reliability, or terms. OmInsights should own normalized shapes and allow multiple providers behind:

```text
LegalCourtDataProvider
  fetch_by_cnr()
  refresh_case()
  fetch_orders()
  fetch_cause_list()
  fetch_court_structure()
```

The UI and matter service consume OmInsights-normalized drafts, not provider payloads.

### 6.5 Visible Uncertainty And Human Verification

Legal AI should not merely cite sources. It should expose what it does not know.

Trust states should be visible in the UI wherever AI or provider data creates a matter object:

- `Verified`: a human reviewed and accepted it.
- `AI-extracted`: useful but not yet safe to rely on.
- `Cannot determine`: the system found insufficient evidence.
- `Conflicting sources`: court data, uploaded documents, or lawyer notes disagree.
- `Manual`: created directly by the lawyer/team.

This makes review behavior part of the product, not an afterthought. The lawyer should learn that OmInsights is careful with uncertainty, not pretending to be omniscient.

### 6.6 What Is Commodity Versus Moat

Commodity or weakly defensible:

- CNR lookup;
- case status display;
- order summary;
- generic reminders;
- generic document upload;
- generic legal research search;
- generic drafting chat;
- basic matter list and calendar views.

Potential moat:

- reviewed matter memory across public court data and private matter files;
- obligation lifecycle history;
- proof-linked compliance tracking;
- source-linked readiness packets;
- visible uncertainty and conflict states;
- matter-scoped research attached to verified facts;
- firm memory of similar matters, prior arguments, prior outcomes, and reusable work product.

The product should spend as little custom engineering as possible on commodity surfaces and as much product attention as possible on reviewed readiness, change, and obligation behavior.

### 6.7 Why This Can Still Fail

This strategy fails if:

- lawyers treat OmInsights as an occasional summarizer, not a weekly workflow;
- CNR import is impressive but not enough to trigger matter setup;
- lawyers refuse to upload private documents;
- readiness packets are trusted only after manual rechecking, creating no real time saving;
- AI extraction misses or invents obligations;
- the product requires too much setup per matter;
- customer acquisition depends on expensive one-to-one consulting;
- competitors copy the visible UX before OmInsights owns the private matter memory layer;
- the platform's technical risks degrade trust, especially silent retrieval fallback, session contamination, JSON truncation, or cache pollution.

Every beta should actively try to falsify these risks.

### 6.8 Aha Moment Risk Register

The three intended "aha" moments are valuable because they are practical. They are also where trust can break fastest. The product must therefore treat each one as a risk-managed workflow, not a slogan.

#### Aha 1: It Caught A Court Direction With No Proof Linked

Target moment:

```text
Court directed reply filing. No proof document linked yet.
```

Difficulty: high.

This is the hardest moment because it requires both legal-text understanding and matter-state reconciliation. The safe version has two layers:

- deterministic layer: BS can show reviewed obligations with no linked proof document;
- AI extraction layer: CE can later extract actual court directions from linked uploaded order PDFs, with source refs and review gates.

Architecture leverage:

- BS owns the obligation ledger, proof links, review status, and deterministic packet.
- CE owns order-direction extraction and confidence-aware reasoning.
- MCP can expose read-only matter/order/document tools so CE retrieves only scoped matter sources.
- The review gate prevents AI candidates from becoming verified legal state without lawyer action.

Primary risks:

| Risk | Severity | Why it matters | Mitigation |
| --- | --- | --- | --- |
| Uploaded order PDF missing | High | eCourts may provide order metadata but the reliable analysis source should be the lawyer-linked PDF. | Treat provider order metadata as a review prompt, not a direction. Prefer lawyer-uploaded orders for extraction. |
| Hallucinated direction | High | AI may convert procedural language into a false obligation. | Require source refs, low extraction aggressiveness, `cannot_determine`, and lawyer review before persistence as verified. |
| Ambiguous Indian order language | High | Orders often mix adjournment, submissions, oral observations, and directions. | Prefer fewer high-confidence candidates; track acceptance rate; tune prompts when acceptance drops. |
| Regional-language or scanned orders | Medium | OCR and translation quality may be uneven across courts. | Mark unsupported/low-quality text as `cannot_determine`; do not force extraction. |
| Wrong proof document linked | Medium | A linked document may not actually satisfy the court direction. | Store proof links as lawyer-reviewed evidence, not automatic compliance. Packet copy should say "proof linked," not "complied," unless verified. |
| Silent quality drift | Medium | Model or prompt changes can reduce extraction quality without obvious runtime failure. | Track accept/edit/dismiss rates per source and model metadata; reduce extraction when quality falls. |
| Cost per order extraction | Medium | Order text calls plus LLM extraction can become expensive on matters with many orders. | Run extraction only on selected/latest orders first; meter provider/LLM calls; avoid background extraction before beta economics are known. |

Required product posture:

- AI can create candidates.
- Only the lawyer can verify obligations.
- The packet can safely say "no proof linked" only when the obligation exists in the reviewed ledger or is clearly marked unreviewed.

#### Aha 2: It Shows What Changed Since I Last Looked

Target moment:

```text
New order uploaded. Next date changed. This matter needs review.
```

Difficulty: medium.

This is mostly a Business Service problem before it is an AI problem. The first beta version should use defensive diffing over normalized eCourtsIndia responses, not CE reasoning.

Architecture leverage:

- BS owns stored normalized matter state and change signals.
- eCourtsIndia adapter provides fresh case detail or refresh results behind the provider contract.
- CE can later summarize or rank changes, but the first change ledger should be deterministic.

Primary risks:

| Risk | Severity | Why it matters | Mitigation |
| --- | --- | --- | --- |
| Provider returns less data than before | High | Naive diffing may interpret temporary sparse data as deleted history. | Generate added/changed signals only; treat missing historical data as provider warning unless confirmed. |
| Provider data is stale despite recent check | High | Court portals and providers can lag after hearings. | Show both "last checked by OmInsights" and "provider data may lag after hearing." |
| Async refresh mismatch | Medium | Provider refresh may be asynchronous while case detail is synchronous/cached. | Use fast case detail for normal check; reserve deep refresh for explicit later flow. |
| Rate limits and provider cost | Medium | Refreshing many matters can burn credits and hit limits. | Start with per-matter manual refresh, cooldowns, and cost logging. Avoid "refresh all" in MVP. |
| Noisy changes | Medium | Formatting, counsel spelling, or metadata churn can distract lawyers. | Signal only material fields first: next date, status/stage, new hearing, new order, important party/counsel changes. |
| Time-zone/date parsing errors | Medium | Wrong next-date comparison destroys trust immediately. | Normalize dates in adapter; keep raw source date in source refs; test AP/Telangana examples. |
| Duplicate change signals | Low | Repeated checks may create repeated "new order" notices. | Use stable source refs/hashes and idempotent change creation. |

Required product posture:

- Refresh is manual first.
- Change signals are conservative.
- Missing provider data is a warning, not a destructive update.

#### Aha 3: It Says Cannot Determine Instead Of Making Things Up

Target moment:

```text
I found no reliable source for this. Please review manually.
```

Difficulty: medium technically, hard culturally.

The data model already supports trust states. The harder part is preserving product discipline as the system becomes more capable. Legal users will forgive visible uncertainty more than invisible confidence errors.

Architecture leverage:

- BS can require trust states on legal matter objects.
- CE can be prompted to return structured output with `source_refs`, confidence, and `cannot_determine`.
- MCP tool schemas can require source refs and fail closed when required fields are missing.
- UI can keep uncertainty visible instead of burying it in tooltips or logs.

Primary risks:

| Risk | Severity | Why it matters | Mitigation |
| --- | --- | --- | --- |
| LLM confidently wrong | High | One plausible false legal claim can destroy trust. | Source-ref requirement, structured output validation, conservative prompts, and human review gates. |
| Trust-state drift | High | New code paths may create legal objects without uncertainty metadata. | Repository/model validation; tests asserting non-null trust state for timeline, obligations, packets, and AI outputs. |
| Source-map gaps | High | A claim without a source becomes impossible to audit later. | No readiness claim without source ref or explicit assumption/cannot-determine marker. |
| `cannot_determine` fatigue | Medium | Too many uncertain outputs can make the tool feel useless. | Track cannot-determine rate and lawyer acceptance; tune extraction to produce fewer, higher-quality candidates. |
| Lawyer rubber-stamping | Medium | Users may accept unreviewed items too quickly. | Make review state obvious, preserve audit trail, and capture acceptance/edit/dismiss metrics. |
| Prompt injection from uploaded documents | Medium | User-uploaded or provider text could contain adversarial instructions. | CE must keep source text as data, not instructions; MCP tools must return structured data only. |
| UI hides uncertainty | Medium | If trust labels become decorative, lawyers may rely on unsafe output. | Keep trust badges on every AI/provider-created object and packet section. |

Required product posture:

- `cannot_determine` is a strength, not a failure state.
- The product should never hide uncertainty to look smarter.
- AI output is always a candidate until reviewed.

#### Cross-Cutting Platform Risks

These risks are not tied to one aha moment but can damage the whole legal vertical.

| Risk | Severity | Mitigation |
| --- | --- | --- |
| Provider lock-in or terms change | High | Keep provider-neutral contracts; preserve eCourtsIndia as primary only while coverage, terms, and price hold; keep fallback-provider research warm. |
| Raw snapshot expiry breaks audit trail | High | Expire raw payloads per retention policy, but preserve durable source metadata and normalized source refs for packet audit continuity. |
| Tenant or matter context bleed | Critical | Every BS, CE, MCP, and FP legal path must carry `business_id`; linked-document search must be matter-scoped; beta isolation tests are mandatory. |
| CE outage or timeout | Medium | Deterministic BS readiness packet remains useful without CE; CE sections degrade to pending/failed warnings. |
| MCP tool failure | Medium | Tool failures should return typed warnings; they must not delete or overwrite matter state. |
| Document processing lag | Medium | Packet should show document processing state and avoid claiming a document was searched if chunks are not ready. |
| Cost surprise | Medium | Track provider and LLM calls per matter/lawyer; use manual refresh and selected-order extraction before background automation. |
| Privacy or privilege breach | Critical | No provider tokens or privileged document text in logs/errors; clear deletion path before real beta; no model training on legal matter data. |
| Overcomplicated UX | High | Keep the first story linear: paste CNR, check updates, link docs, review obligations, prepare. Layer-later features stay out until retention is proven. |
| False legal-advice perception | High | Product copy must say source-linked readiness and review support, not autonomous legal advice. Client-facing outputs require lawyer review. |

#### Additional Operational Risks

These risks are lower than hallucination, provider failure, or context bleed, but they are very real in early beta because they affect the first user impression and matter lifecycle accuracy.

| Risk | Severity | Why it matters | Mitigation |
| --- | --- | --- | --- |
| Sparse first import / empty-state disappointment | Medium | If the first CNR returns one hearing entry, no orders, no next date, and no obligations, the product can look useless even though the provider data is sparse. | Import preview should set expectations: show found/missing/needs-review counts and say "court portal data is limited; link your own documents to enrich readiness." |
| Stale or superseded obligations | High | A previously valid direction may be completed, overtaken by a later order, or irrelevant after the next hearing; repeating it makes the packet look broken. | Add lifecycle states such as `open`, `in_progress`, `completed`, `superseded`; after a later hearing/refresh, flag old open obligations as "review whether still active" instead of auto-closing. |
| Multi-CNR or related-matter confusion | Medium | Original case, appeal, revision, interim application, and connected matters may produce overlapping timelines and duplicate obligations if imported separately. | For beta, treat each CNR as a separate matter and state related-matter linking is layer-later; later detect possible related matters by parties/court/reference. |
| CE slow but not down | Medium | A 20-30 second CE response can feel like failure even if it eventually succeeds. | Deterministic packet sections render first; CE sections degrade to "AI sections pending/failed" after the budget, with no blocking spinner. |
| Client or junior edits create source conflicts | Medium | Team members may update notes or documents in ways that conflict with provider data or prior reviewed obligations. | Preserve reviewed state, show `conflicting_sources`, and require lawyer review before overwriting verified facts. |
| Provider correction after prior import | Medium | Court/provider data may correct a date, party name, or order record after OmInsights already stored the old value. | Refresh should create a correction/change signal with old/new values and source timestamp, not silently overwrite reviewed state. |
| Duplicate document or wrong document role | Low | The packet quality depends on document roles; wrong role tagging can make readiness sections misleading. | Keep roles editable, show unclassified documents, and avoid hard required-document claims until roles are reviewed. |

Required product posture:

- Sparse data is not failure; hidden sparse data is failure.
- Obligations need a lifecycle, not only an accepted/dismissed review state.
- CE must never block deterministic readiness.
- Related matters are acknowledged but not solved in the first beta.

#### Business, PMF, And GTM Risks

These risks decide whether OmInsights becomes a business, not just a technically impressive product.

| Risk | Severity | Why it matters | Mitigation |
| --- | --- | --- | --- |
| Clever demo without repeat use | High | A lawyer may enjoy CNR import once but never return before hearings. | Beta must measure pre-hearing repeat usage, packet generation, refreshes, and reviewed obligations across multiple hearings. |
| Generic AI wrapper perception | High | If users see only chat, summary, or drafting, horizontal AI tools and competitors can copy the perceived value. | Keep the first surface around matter readiness, source inspection, proof links, and reviewed obligations, not generic Ask AI. |
| Competitive feature parity | High | Competitors already claim eCourts sync, alerts, AI briefs, client updates, drafting, and legal research. | Differentiate on reviewed matter memory, obligation lifecycle, visible uncertainty, and source-linked readiness rather than feature breadth. |
| Low willingness to pay | High | Indian SMB legal buyers can be frugal and may expect cheap/free tools. | Test paid beta early; price around active matters and hearing readiness value; avoid unlimited provider calls at low price. |
| Founder-led custom setup trap | High | Early users may ask for chamber-specific workflows, templates, dashboards, or document cleanup that do not generalize. | Services-assisted onboarding is allowed only when it teaches repeatable product patterns; record and reject one-off customization by default. |
| Multi-vertical dilution | Medium | Legal is the sharpest wedge; expanding to CA/consultant workflows before legal retention can blur product focus. | Treat other verticals as platform future upside; do not split product attention until legal readiness has paid repeat use. |
| Distribution trust gap | High | Lawyers often buy through trust, referrals, and proof, not self-serve SaaS ads. | Start founder-led with known litigators, bar/chamber relationships, WhatsApp demo loops, and one-real-hearing proof stories. |
| Enterprise distraction | Medium | Large firms can create long procurement cycles and security demands before product-market fit. | Target solos and small chambers first; treat enterprise interest as learning unless it converts without bespoke roadmap commitments. |
| Overbuilding before beta truth | High | More features can hide that the core loop is not yet must-pay. | Every new feature must map to one readiness input or validation metric; layer-later features stay parked until retention proves the loop. |
| Free-pilot comfort | Medium | Free users may praise the product without buying or changing behavior. | Every pilot needs a conversion date, price test, or written commitment condition. Praise without usage/payment is not validation. |

Required business posture:

- The product is not validated until lawyers pay or commit after using it on real matters.
- PMF evidence is behavior, not compliments.
- Future agents should prefer one painful workflow used repeatedly over five impressive features used once.

#### Risk Posture By Phase

Phase 0-1:

- prove provider access and source inspection;
- keep deterministic import/review flow safe;
- no AI-generated court-direction claims.

Pre-Phase 3 readiness inputs:

- add manual refresh, document roles, proof links, and post-hearing notes;
- enrich deterministic readiness without increasing AI risk.

Phase 3 CE augmentation:

- add CE extraction only behind source refs, confidence thresholds, and review gates;
- reject or downgrade outputs without source support;
- measure extraction quality through accept/edit/dismiss rates.

Product beta:

- require deletion path, provider terms signoff, tenant isolation smoke tests, cost tracking, and trust/privacy notice before real lawyer data is treated as product beta.

## 7. What OmInsights Should Build

Build the legal vertical as a matter readiness system in phases.

### Phase 0: Provider Proof And Real Response Study

Status as of 2026-05-03: **locked for beta foundation**.

Goal:

- prove court-data providers with real CNRs before building UI around assumptions.

Build:

- `EcourtsIndiaCourtDataAdapter` proof first.
- `IndianKanoonLegalResearchAdapter` proof in parallel or immediately after court-data proof.
- Keep `SurepassEcourtsAdapter` only as a fallback/provider-comparison path unless eCourtsIndia access, reliability, terms, or coverage fail.
- Local smoke script or controlled backend-only probe.
- Normalize response into draft models:
  - `LegalMatterImportDraft`
  - `LegalTimelineEventDraft`
  - `LegalCourtOrderDraft`
  - `LegalCourtSnapshot`

Validate:

- district court CNR;
- high court CNR;
- old disposed case;
- active case with next date;
- invalid CNR;
- latency and error shape;
- order availability;
- hearing history completeness;
- party/court/case-type field reliability;
- storage/license rights.

Inputs needed from user:

- one or more real CNRs safe to test;
- permission to store raw response snapshots locally during proof;
- pricing/rate-limit/license/storage terms from eCourtsIndia and Indian Kanoon;
- Surepass, LegalKart, and Kleopatra access only if needed for fallback or provider comparison.

Do not build yet:

- UI import flow;
- auto-refresh;
- dashboard;
- case-number wizard;
- order PDF ingestion.

Locked implementation:

- Provider contracts are separated by domain:
  - `LegalCourtDataProvider` for court lifecycle data.
  - `LegalResearchProvider` for legal research and authority data.
- eCourtsIndia is the primary court-data provider for Phase 1.
- Indian Kanoon is the legal research provider, not a court lifecycle provider.
- Provider adapters live inside the legal vertical boundary under `api/verticals/legal/adapters/`.
- Provider errors are mapped to safe typed errors instead of leaking raw HTTP/provider exceptions.
- Proof endpoints are development/proof-gated.
- Raw provider payload return is gated and redacted; raw snapshot persistence is handled by Phase 1.

Tested and learned:

- Live eCourtsIndia CNR detail worked for AP/Telangana-region proof data.
- `APHC010571632023` returned a populated APHC matter with parties, status, stage, next date, filing details, hearing history, and order metadata.
- For that CNR, the provider returned enough data to normalize:
  - 1 matter draft;
  - 16 timeline events;
  - 10 order records;
  - 10 order-review candidates;
  - 2 change signals.
- Invalid CNR and provider-error paths were designed to fail safely through typed provider errors.
- Real provider data is useful but irregular enough that OmInsights must keep normalization defensive and trust states visible.
- Full AP/Telangana validation matrix was executed on 2026-05-03:
  - `APHC010571632023`: AP High Court pending matter with rich hearing/order data; 16 timeline events, 10 order records, 2 change signals.
  - `APHC010000022023`: AP High Court pending matter with order data but missing next date; produced `FIELD_MISSING` warning for `next_date`.
  - `APHC010654082016`: AP High Court disposed matter with orders/judgment; 4 timeline events, 6 order records, 2 change signals.
  - `TSHC040005022025`: Telangana district/city court pending matter with future next date; 1 timeline event, 1 change signal.
  - `TSHC010000012023`: Telangana district/city court pending matter with long hearing history; 23 timeline events, 1 change signal.
  - `TSHC999999992026`: invalid CNR returned safe typed `LEGAL_PROVIDER_NOT_FOUND` with HTTP 404 mapping.
- eCourtsIndia search was used successfully to discover AP/Telangana validation candidates, including a Telangana district matter with a future next date.
- Repeatable manual harness exists at `om-insights-business-service/tests/verticals/legal/live_provider_validation.py`; it prompts for the provider token, does not persist raw payloads, and intentionally stays out of CI because it consumes provider credits.

Saved for later, not Phase 0:

- provider comparison with Surepass/LegalKart/Kleopatra unless eCourtsIndia fails on reliability, terms, or coverage;
- full commercial/provider terms audit beyond beta gating;
- shared production HTTP connection pooling;
- async bulk refresh and daily polling;
- order PDF + AI ingestion cost/quality validation.

### Phase 1: CNR Import With Review

Status as of 2026-05-03: **locked for lawyer demo and beta foundation**.

Goal:

- turn "create matter" from a blank form into "paste CNR, verify, save";
- seed the obligation ledger and change surface from day one.

Build:

- backend endpoint:
  - `POST /v1/businesses/me/verticals/legal/matters/import-cnr/preview`
  - `POST /v1/businesses/me/verticals/legal/matters/import-cnr/confirm`
- UI:
  - `Import from CNR` on matter list;
  - CNR + court type input;
  - matter draft preview;
  - editable confirm form;
  - clear warnings for stale/incomplete provider data.
- collections:
  - `vertical_legal_court_snapshots`
  - `vertical_legal_matter_timeline`
  - `vertical_legal_action_ledger`
  - `vertical_legal_change_signals`
- fields:
  - `source = ecourtsindia | indian_kanoon | surepass_ecourts | legalkart | manual`
  - `last_synced_at`
  - `last_reviewed_at`
  - `sync_status`
  - `source_confidence`
  - `source_warnings`
  - `trust_state`
  - `change_kind`
  - `is_new_since_last_review`

AI role:

- deterministic mapping and normalization first;
- if provider returns hearing history or order metadata, create review prompts; extract candidate obligations only after a linked uploaded order PDF is available;
- every extracted obligation starts as `ai_extracted_needs_review`;
- if the uploaded order PDF is absent, unreadable, or ambiguous, create a `cannot_determine` review flag instead of inventing;
- no long-form generative hearing brief yet.

Default matter-list view:

- show matters with new court/provider activity since last review before plain next-date sorting;
- examples:
  - new order uploaded;
  - next date changed;
  - listed on tomorrow's cause list;
  - unreviewed obligation extracted;
  - conflicting source detected.

Manual refresh:

- include a controlled `Check for updates` action once provider terms/cost permit;
- do not build background polling until cost, coverage, and adoption are validated.

Inputs needed from user:

- use eCourtsIndia as Phase 1 primary unless real CNR tests show material failure;
- decide import limits by plan;
- decide whether raw court snapshots may be retained permanently or purged after normalization.
- provide sample orders where court directions are explicit, implicit, and absent.

Locked implementation:

- Backend:
  - `POST /v1/businesses/me/verticals/legal/matters/import-cnr/preview`
  - `POST /v1/businesses/me/verticals/legal/matters/import-cnr/confirm`
  - confirm returns both `matter_id` and `snapshot_id`;
  - confirm is idempotent for an already-confirmed snapshot;
  - raw snapshots are stored in `vertical_legal_court_snapshots` with 90-day TTL;
  - timeline rows are stored in `vertical_legal_matter_timeline`;
  - order-review/action-ledger rows are stored in `vertical_legal_action_ledger`;
  - change signals are stored in `vertical_legal_change_signals`;
  - source linkage is preserved through `source_snapshot_id` and related source refs.
- UI:
  - legal vertical renders inside the existing Shell and My Business workspace;
  - matter list has `Import CNR`, change badges, changed-matters-first behavior, and matter cards;
  - import preview shows a plain-language found/missing/needs-review summary before save;
  - matter detail has Overview, Timeline, and Obligations tabs;
  - obligations can be accepted or dismissed in one click;
  - documents can be explicitly linked to a matter;
  - import evidence drawer shows lawyer-readable normalized evidence first and keeps technical JSON collapsed;
  - field-level source labels are UI-derived for beta: `Provider returned`, `OmInsights created`, `Needs review`, and `Missing`.

Tested and locked evidence:

- Logged-in legal business `OmFirm` reached `/my/business/vertical/legal` inside the Shell.
- CNR `APHC010571632023` imported through the real UI path.
- Preview produced:
  - 16 timeline events;
  - 10 order records;
  - 10 order-review candidates;
  - found/missing/needs-review summary.
- Confirm produced a real matter and navigated to matter detail.
- Matter list then showed:
  - 1 active matter;
  - 2 new court updates;
  - changed matter surfaced with update badge.
- Matter detail showed:
  - `Timeline 16`;
  - `Obligations 10`;
  - recent court activity;
  - import audit;
  - document linking;
  - readable import evidence.
- A UI race where workflow rows loaded before identity scope settled was fixed by loading timeline/obligations/change signals after the matter load resolves.
- Lazy legal pages now register required Lucide icons, avoiding blank icon boxes and runtime icon errors.

Beta lock decision:

- Phase 1 is sufficient for a lawyer demo and beta intake foundation.
- Phase 1 is not yet the full moat; it proves the CNR-to-matter trust chain.
- The core demo story is:

```text
Paste CNR -> see what court data returned -> save matter -> inspect what OmInsights created -> review order records -> link private documents.
```

No longer saved for Phase 2; now built in the local golden path:

- CE-backed extraction of actual court directions from linked uploaded order PDFs;
- obligation edit history and proof-document linkage;
- readiness packet generation;
- reviewed obligation lifecycle, relevance, source coverage, confidence labels, and beta false-negative feedback.

Still saved for after the current release/certification path:

- true backend field-level provenance with provider field path, transformation rule, confidence, and human verification history;
- background refresh and cost-aware polling;
- case-number/party-name wizard;
- cause-list daily desk;
- matter-scoped Ask AI with Indian Kanoon authority lookup;
- client update sending, WhatsApp integration, billing, dashboards, and mobile app.

### Phase 2: Matter Timeline And Verified Obligation Ledger

Goal:

- convert court data, lawyer activity, and reviewed obligations into a source-linked lifecycle.

Built locally:

- timeline event types:
  - `court_hearing`
  - `court_order`
  - `filing`
  - `client_instruction`
  - `lawyer_note`
  - `task_created`
  - `deadline`
  - `document_linked`
  - `compliance_proof`
- action ledger:
  - `action_id`
  - `matter_id`
  - `source_type`
  - `source_ref`
  - `description`
  - `responsible_party`
  - `owner`
  - `due_date`
  - `proof_required`
  - `proof_document_ids`
  - `status`
  - `confidence`
  - `review_status`
  - `trust_state`
  - `client_safe_summary`
- UI:
  - timeline tab;
  - obligations/actions tab;
  - source inspection drawer;
  - manual post-hearing capture.
- CE/MCP obligation extraction from linked order PDFs only;
- raw structured CE passthrough without final synthesis rewrite;
- exact document scope enforcement;
- `coverage_estimate` and "not complete" copy;
- `lawyer_action` card headlines with original court wording retained;
- advisory obligation fields for kind, relevance, urgency/risk, repetition, likely duplicate, and non-obligation filtering.

AI role:

- extract candidate obligations/deadlines from linked order PDFs; use hearing notes as context only in V1;
- classify action type and urgency;
- never mark AI-extracted obligations as verified until user review.
- distinguish "court direction," "client/internal task," and "filing/compliance proof" so the lawyer can see what is legally required versus operationally helpful.

Obligation extraction quality bar:

- prefer fewer, higher-confidence extractions over comprehensive but noisy lists;
- target: at least 70% of extracted obligations should be accepted by the lawyer on review;
- if extraction quality is below 50% acceptance, reduce extraction aggressiveness and increase `cannot_determine` usage;
- it is better to show 3 correct obligations plus "2 sections could not be analyzed" than 8 obligations where 5 are wrong.

Inputs needed from user:

- examples of hearing notes and order directions;
- preferred action statuses;
- whether solo lawyers need owner assignment or only status/due date.

Current release gaps:

- target-environment browser QA after serving MCP runtime cache refresh;
- async/polling extraction and stale pending-run repair if real P95 latency approaches API/front-door limits;
- normalized cost-unit accounting once CE/MCP provider cost details are stable.

### Phase 3: Prepare For Next Hearing

Goal:

- create the first complete moat surface over the already-seeded obligation ledger and change signals.

Built locally:

- button: `Prepare for next hearing`.
- output: `Matter Readiness Packet`.
- deterministic BS packet sections for matter facts, sync state, timeline changes, hearing notes, open obligations, unanalyzed sources, document readiness, proof status, missing proof warnings, cannot-determine warnings, and source map;
- AI sections limited to `last_order_summary`, `next_hearing_preparation`, and `missing_untrusted_inputs`;
- Preparation tab as a 30-second confidence page with full packet detail collapsed;
- copy-as-text for WhatsApp/SMS-style sharing.

Explicitly not built in V1:

- readiness score or percentage;
- client update draft;
- suggested hearing note;
- legal strategy or risk scoring;
- speculative likely-next-step section.

AI role:

- structured generation over the Matter Readiness Graph;
- cite every factual statement to source;
- mark unsourced statements as assumptions;
- produce "cannot determine" rather than inventing.
- preserve trust states item by item, not only at packet level.

Generation time budget:

- deterministic packet content should be visible immediately;
- AI augmentation target remains under 15 seconds after target-environment QA;
- if AI generation degrades or times out, the deterministic packet remains usable;
- pre-compute or incrementally refresh stable packet inputs when the matter changes instead of doing every computation only after the lawyer clicks `Prepare for next hearing`.

Inputs needed from user:

- sample matters from real lawyer workflows;
- what a good one-page hearing brief should look like;
- what "documents to carry" means for different practice areas;
- client update tone preference.

### Phase 4: Matter-Scoped Ask AI

Goal:

- make Ask AI case-aware without creating a second chat system.

Build:

- `Ask AI about this matter` entry point.
- Preselect:
  - linked documents;
  - timeline;
  - reviewed action ledger;
  - selected KB/style guides.
- Use existing Business Service query proxy to Context Engine.
- Preserve full response metadata.

AI role:

- answer questions from matter context;
- distinguish court-data source vs uploaded document source vs lawyer note;
- expose citation/source panel.

Inputs needed from user:

- common matter questions lawyers ask before hearings;
- whether to include unreviewed AI-extracted actions in query context by default.

### Phase 5: Order-To-Actions And Client Update

Goal:

- make every new order produce reviewed next actions and client communication.

Build:

- upload/fetch order;
- AI extracts:
  - operative part;
  - directions;
  - deadlines;
  - parties responsible;
  - next date/purpose;
  - compliance evidence required.
- user reviews;
- system creates actions and draft client update.

AI role:

- extraction plus draft generation;
- mandatory human review before marking actions verified or sending client update.

Inputs needed from user:

- order samples from different courts;
- examples of good client updates in English/Hindi/regional language;
- approval workflow: solo vs junior-to-senior.

### Phase 6: Daily Matter Desk

Goal:

- turn individual readiness into a daily operating surface.

Build only after enough matter data exists:

- today/tomorrow/this week matters;
- readiness score per matter;
- stale court data warnings;
- unreviewed order/action extractions;
- urgent deadlines;
- missing documents;
- client updates pending approval;
- conflicts across courts/times.

AI role:

- prioritize based on risk and readiness;
- generate morning brief from verified data.

Inputs needed from user:

- what a lawyer wants at 7:30 AM vs 9 PM;
- whether WhatsApp/email/calendar integration is needed in first paid pilot.

### Phase 7: Drafting From Verified Matter Facts

Goal:

- drafting becomes safe because it starts from verified matter facts, not freeform prompt text.

Build:

- draft modes:
  - client update;
  - hearing note;
  - affidavit checklist;
  - application outline;
  - written submission outline;
  - notice/reply only after template validation.
- fact gate:
  - sourced fact;
  - assumption;
  - missing fact;
  - disputed fact;
  - privileged/internal note.
- citation gate:
  - only verified authorities;
  - provider/source link;
  - proposition check when possible.

AI role:

- draft with source map and review checklist.

Inputs needed from user:

- preferred templates;
- lawyer-approved examples;
- practice-area priority: Section 138, civil recovery, writ, bail, property, family, arbitration, NCLT, consumer.

### Phase 8: Firm Memory And Similar Matter Retrieval

Goal:

- compound value across matters.

Build:

- "similar matters we handled";
- prior arguments used;
- prior outcomes;
- reusable issue packs;
- reusable document bundles;
- what worked/what failed notes;
- conflict-aware retrieval.

AI role:

- retrieve internal prior work product and explain relevance;
- never expose another client's data unless within authorized firm scope.

Inputs needed from user:

- whether the first target customer is solo, chamber, or small firm;
- data-sharing boundaries inside a firm;
- retention and deletion rules.

## 8. What Not To Build First

Do not build these until Phase 0-3 are proven:

- broad lawyer OS dashboard;
- billing/time tracking;
- client portal;
- WhatsApp sending;
- background auto-refresh/polling at scale;
- case-number wizard;
- party-name search;
- judge analytics;
- research database clone;
- general legal drafting marketplace;
- limitation calculator for every statute;
- mobile app.

Reason:

- competitors already market these;
- each adds complexity before the core moat is proven;
- lawyers adopt when the tool removes one urgent daily pain, not when it asks them to migrate their whole practice.

### 8.1 Beta Product Boundary

The beta product should be deliberately smaller than the strategy.

Phase 0-1 beta foundation is now locked and includes:

- provider-neutral court-data and research provider contracts;
- eCourtsIndia CNR import proof with real response normalization;
- Indian Kanoon research adapter proof;
- CNR import preview and confirm-save;
- 90-day raw snapshot audit trail;
- normalized matter, timeline, order-review, and change-signal persistence;
- source-linked matter detail with Overview, Timeline, Obligations, document linking, and import evidence;
- lightweight field-level source labels for lawyer-readable trust;
- manual accept/dismiss review for imported order-review candidates.

Beta must include:

- CNR import preview and confirm-save;
- matter title, parties, court, next date, stage, hearing history, and order list from provider data;
- document linking for a small number of key matter files;
- timeline seeded from court data and user notes;
- candidate obligation extraction from linked uploaded order PDFs when available;
- manual review of every candidate obligation;
- trust state on every AI/provider-created object;
- "what changed since last review" matter list behavior;
- `Prepare for next hearing` packet with source links, missing items, cannot-determine flags, and client-safe draft;
- source inspection drawer or equivalent source trace;
- simple export/copy for hearing notes and client updates.

Still required before full paid beta:

- CE-backed extraction of actual court directions from linked uploaded order PDFs;
- source-linked readiness packet;
- clear beta data deletion execution path;
- provider terms confirmation for storage, display, and commercial beta use;
- 3-5 lawyer pilot scripts and capture forms.

Beta must not include:

- full legal OS dashboard;
- billing;
- client portal;
- automated WhatsApp sending;
- automated background refresh at scale;
- broad drafting marketplace;
- all-practice-area templates;
- mobile app;
- autonomous legal agents;
- irreversible external actions.

Beta success requires a narrow product that a lawyer can use before a real hearing within one sitting.

### 8.2 Product Quality Bar Before Lawyer Demos

Phase 0-1 lawyer demo gate: **passed on 2026-05-03 for AP/Telangana MVP validation**.

Passed checks:

- legal vertical appears inside the existing Shell for a legal-domain business;
- `Import CNR` is visible as the primary legal action;
- real CNR preview returns in the UI;
- confirm-save creates a populated matter detail page;
- timeline and order-review counts match backend confirm counts;
- matter list surfaces new court activity;
- import evidence is lawyer-readable before technical JSON;
- raw provider evidence remains available behind collapsed technical sections;
- API tokens were not committed into source or docs during testing;
- focused Phase 0-1 legal regression tests pass for provider normalization and import persistence;
- AP/Telangana provider validation covered active APHC, disposed APHC, active Telangana district/city, order metadata, missing-field warning, and invalid-CNR safe failure.

Remaining demo cautions:

- the tested matter's next date is already in the past relative to 2026-05-03, so the list correctly shows it as overdue;
- current order reviews are deterministic "review imported order record" candidates, not CE-extracted court directions;
- limitation date is currently marked missing when not returned by provider;
- field-level labels are UI-derived beta labels, not a full backend provenance ledger.

Beta onboarding must be completable in under 5 minutes:

- register account through the existing onboarding flow;
- select the `Legal` domain through the existing domain flow;
- see `Import from CNR` as the first prominent legal action;
- paste one CNR and see an import preview in under 10 seconds for normal provider latency;
- confirm import and land on a populated matter detail page with timeline and trust states;
- if the lawyer cannot reach a populated matter detail page in 5 minutes, onboarding is too slow.

Do not take the product to beta lawyers if any of these are unresolved:

- imported court data cannot be inspected against the raw provider source;
- AI-generated obligations are not clearly marked as unreviewed;
- readiness packet contains factual claims without source references or assumption markers;
- stale court data warning is absent;
- invalid/failed CNR flow is confusing;
- document retrieval silently falls back without user-visible uncertainty in legal workflows;
- session or matter context can bleed across users, businesses, or matters;
- the product cannot delete pilot matter data on request;
- API tokens, provider payloads, or user documents risk being exposed in logs or UI errors.

This is a trust product. A polished but unsafe demo is worse than no demo.

## 9. Provider Evaluation Matrix

Every court-data provider must be tested against the same matrix.

Providers:

- eCourtsIndia
- Indian Kanoon for legal research and citation context, not court lifecycle import
- Surepass
- LegalKart
- Kleopatra
- LegalIntelli or other monitoring provider if API access exists

Test cases:

- active district court CNR;
- active high court CNR;
- disposed case;
- case with recent order;
- case with missing order;
- invalid CNR;
- stale/portal-delayed matter.

Score:

- CNR detail completeness;
- hearing history completeness;
- order metadata availability;
- uploaded order PDF access;
- cause-list coverage;
- refresh support;
- latency;
- error clarity;
- data freshness;
- pricing;
- storage/license terms;
- commercial embedding terms;
- rate limits;
- support responsiveness.

## 10. Data And Architecture Boundaries

Business Service:

- owns vertical CRUD, court import, provider adapters, snapshots, timeline, action ledger, and matter readiness API surfaces.
- must not own LLM prompt assembly or tool selection.

Context Engine:

- owns matter-readiness generation, source-grounded synthesis, prompt assembly, and LLM orchestration when AI is needed.

MCP tools:

- should eventually expose matter-specific tools:
  - `legal_matter_search`
  - `legal_order_extract_actions`
  - `legal_prepare_hearing`
  - `legal_draft_client_update`
  - `legal_verify_citations`

File Processing:

- owns parsing/chunking/OCR where document ingestion requires it.
- legal-specific parsing should be config/tool-driven, not hardcoded in UI.

OmInsights UI:

- renders matter workflow and review states.
- never calls court providers or Context Engine directly.

## 11. Data Shapes To Design Toward

### LegalMatterImportDraft

```text
provider
provider_request_id
cnr_number
court_type
court_name
case_type
case_number
filing_number
registration_number
status
stage
title
petitioners[]
respondents[]
advocates[]
acts_sections[]
next_date
filing_date
registration_date
source_warnings[]
raw_snapshot_id
```

### LegalTimelineEvent

```text
event_id
matter_id
business_id
event_type
event_date
title
description
source_type
source_ref
confidence
review_status
created_by
created_at
updated_at
```

### LegalActionLedgerItem

```text
action_id
matter_id
business_id
source_event_id
source_document_id
action_type
description
responsible_party
owner_user_id
due_date
priority
status
confidence
review_status
trust_state
client_safe_summary
proof_document_ids[]
created_at
updated_at
```

### LegalChangeSignal

```text
change_id
matter_id
business_id
change_kind
title
description
detected_at
source_type
source_ref
previous_value
new_value
trust_state
is_new_since_last_review
reviewed_at
reviewed_by
created_at
updated_at
```

### MatterReadinessPacket

```text
packet_id
matter_id
generated_at
next_date
readiness_score
stale_data_warnings[]
last_order_summary
pending_actions[]
pending_obligations[]
new_change_signals[]
cannot_determine_items[]
conflicting_source_items[]
missing_documents[]
missing_facts[]
documents_to_review[]
client_questions[]
suggested_hearing_note
client_update_draft
source_map[]
assumptions[]
trust_state_summary
review_status
```

## 12. Immediate Next Steps

1. Treat Phase 0 and Phase 1 as locked beta foundation:
   - do not expand CNR import scope before lawyer feedback;
   - keep eCourtsIndia as primary court-data provider;
   - keep Indian Kanoon reserved for legal research and authority context;
   - keep Surepass/LegalKart/Kleopatra as fallback/provider-comparison candidates only.

2. Keep the AP/Telangana validation matrix as the pre-demo smoke set:
   - rerun it before lawyer demos, provider changes, or beta launch;
   - use `om-insights-business-service/tests/verticals/legal/live_provider_validation.py` for the manual live-provider check;
   - do not turn it into an automatic CI test because it consumes provider credits and depends on live court-provider availability.

3. Prepare lawyer demo script:
   - open My Business -> Matters;
   - paste CNR;
   - show found/missing/needs-review preview;
   - confirm-save;
   - show matter list change badge;
   - show Overview, Timeline, Obligations;
   - show Import evidence and field-level trust labels;
   - link one private document.

4. Build Pre-Phase 3 readiness inputs next:
   - manual `Check for updates` with diff-based change signals;
   - simple document roles on matter links;
   - proof-document linking for obligations;
   - post-hearing quick capture;
   - enrich the deterministic readiness packet from those inputs.

5. Build CE-backed Phase 3 augmentation after the deterministic packet is useful:
   - actual court-direction extraction from linked uploaded order PDFs;
   - AI hearing brief sections with source refs;
   - cannot-determine and conflicting-source flags;
   - Indian Kanoon authority suggestions only where useful.

6. Keep layer-later features out of the first beta story:
   - morning brief dashboard;
   - limitation-risk indicator;
   - related matter detection;
   - client summaries;
   - broad matter-scoped Ask AI.

7. Pilot with 3-5 lawyers:
   - ask them to import 10 real matters;
   - observe whether they trust the readiness output;
   - measure time saved before one hearing.

## 13. What Is Needed From The User

### Provider Access

- eCourtsIndia API terms: storage rights, commercial embedding rights, rate limits, support SLA, failure billing, and refresh behavior.
- Indian Kanoon API terms: commercial use approval, citation/document storage rights, rate limits, and attribution/display requirements.
- LegalKart, Surepass, or Kleopatra demo/access only for fallback validation.
- Any pricing sheet, SLA, storage terms, and support contact for every provider used in beta.

### Real Matter Samples

Provide 5-10 safe sample matters:

- CNR;
- court type;
- matter type;
- known next date;
- whether order history is expected;
- whether matter is active/disposed;
- at least one case with messy/stale data.

Do not provide privileged/private documents until retention/security boundaries are agreed.

### Workflow Examples

Provide anonymized examples of:

- last order;
- hearing note;
- client update message;
- compliance/task list after an order;
- one good hearing brief;
- one bad/missing preparation scenario.

### Product Decisions

Decide:

- first target user: default to litigation-heavy solo advocate or 2-5 lawyer chamber unless beta interviews contradict this;
- first practice area: civil, criminal/bail, Section 138, writ, property, family, NCLT/consumer;
- whether client-facing updates are in scope before pilot;
- whether WhatsApp integration is needed or copy-to-WhatsApp is enough;
- confirm the default 90-day TTL for raw provider snapshots, unless provider terms require shorter retention;
- first pricing test: solo seat, small chamber plan, or matter-volume based plan;
- whether beta users will pay during beta or convert after a time-boxed free trial.

## 14. Validation Metrics

Phase 0:

- provider response success rate across test CNRs;
- average latency;
- field completeness score;
- order/timeline availability;
- provider error clarity.

Phase 1:

- time from CNR paste to saved matter;
- percentage of fields accepted without edit;
- timeline event count and accuracy;
- candidate obligation extraction precision;
- extracted-obligation acceptance rate after lawyer review;
- percentage of imported matters with at least one useful change signal;
- user trust score on imported data.

Phase 0-1 lock checklist as of 2026-05-03:

- [x] Provider contracts separated: court lifecycle versus legal research.
- [x] eCourtsIndia adapter validated with real APHC CNR data.
- [x] eCourtsIndia adapter validated with 5+ AP/Telangana representative CNRs.
- [x] Manual live-provider validation harness added for AP/Telangana pre-demo checks.
- [x] Indian Kanoon adapter validated as research/citation provider.
- [x] Provider errors mapped safely.
- [x] No provider token committed into source/docs.
- [x] CNR import preview built.
- [x] Confirm-save built and returns `matter_id` plus `snapshot_id`.
- [x] Raw provider snapshot stored with 90-day TTL.
- [x] Normalized matter stored.
- [x] Timeline rows stored and visible.
- [x] Order-review obligations stored and visible.
- [x] Change signals stored and visible on list/detail.
- [x] Matter list surfaces new court activity.
- [x] Source/import evidence is lawyer-readable.
- [x] Technical normalized/raw payloads remain available but collapsed.
- [x] Lightweight field-level source labels visible.
- [x] Document linking available on matter detail.
- [x] Obligation accept/dismiss available.
- [x] Initial deterministic readiness packet surface exists without CE/MCP invocation.
- [x] Angular production build passes.
- [x] Focused legal provider/import regression tests pass.
- [x] Browser smoke test passes for the APHC happy path.
- [x] Invalid CNR maps to safe typed provider error.

Current locks and remaining beta gates:

- [x] actual CE extraction of court directions from linked uploaded order PDFs;
- [x] readiness packet enriched by refresh, document roles, proof links, and post-hearing capture;
- [x] Readiness Augmentation V1 three-section AI enrichment;
- [x] brief-first Preparation confidence page with collapsed audit detail;
- [ ] full backend field provenance ledger;
- [ ] provider terms/legal retention signoff;
- [ ] beta data deletion drill;
- [ ] 5-lawyer pilot evidence.

Phase 3:

- time to prepare for hearing before/after;
- number of missed pending actions caught;
- number of obligations verified before hearing;
- number of proof documents linked to obligations;
- number of missing documents/facts identified;
- lawyer trust in packet;
- user agreement with `cannot_determine` and `conflicting_sources` flags;
- source inspection usage.

Pilot success threshold:

- lawyer imports at least 10 matters;
- uses `Prepare for next hearing` for at least 3 hearings;
- reports real time saved or risk caught;
- asks for more matter workflows rather than only "better dashboard."

### 14.1 Beta Validation Experiments

Run these before treating the legal vertical as validated.

1. Founder-led sales test:
   - talk to 30 litigation lawyers in 14 days;
   - success: 10 agree to a demo, 5 provide safe CNRs, 3 agree to a pilot.

2. Matter import trust test:
   - ask 5 lawyers to import 10 real matters each;
   - success: at least 70% of imported fields accepted without edit;
   - success: at least 50% of imported matters produce one useful timeline, order, obligation, or change signal.

3. Hearing readiness test:
   - compare manual prep versus OmInsights readiness for 10 upcoming hearings;
   - success: saves at least 20 minutes per hearing or catches at least one real missed action, missing document, stale source, or client question.

4. Willingness-to-pay test:
   - offer paid beta options instead of only free pilots;
   - solo test: ₹999-₹2,999/month;
   - small chamber test: ₹5,000-₹15,000/month depending on users and matter volume;
   - success: 3 paid pilots or written purchase commitments from serious users.

5. Repeat usage test:
   - measure whether lawyers return without reminders during active hearing weeks;
   - success: 3+ sessions per week per active lawyer during hearing-heavy weeks;
   - success: repeated use of `Prepare for next hearing`, not only one-time CNR import.

6. Tool-demand test:
   - track tool requests and repeated manual workarounds;
   - success: lawyers ask for deeper matter workflows such as order-to-actions, proof linking, client updates, and similar-matter retrieval;
   - warning sign: lawyers ask mostly for prettier dashboard, generic drafting, or broader legal research.

### 14.2 Per-Lawyer Beta Capture

Each beta lawyer should become a structured learning event, not just a usage count.

Capture for every beta lawyer:

- practice area and court types;
- number of active matters;
- current tools: eCourts, diary, Excel, WhatsApp, other legal software, assistants, or juniors;
- CNRs provided and import success rate;
- documents uploaded per matter;
- readiness packets generated;
- time saved per hearing, self-reported;
- missed actions, stale source issues, missing documents, or client questions caught by OmInsights;
- trust objections: what they did not trust and why;
- feature requests: what they asked for next;
- willingness to pay: amount, timing, and conditions;
- peer recommendation signal: yes, no, or conditional.

### 14.3 Decision Gates

Continue if:

- at least 5 lawyers use the product on real active matters;
- at least 50 real matters are imported across pilots;
- at least 10 hearing readiness packets are generated;
- at least 5 packets create measurable time saved, caught risk, or better client/team communication;
- at least 2 users pay, commit to pay, or sign serious LOIs after using the readiness loop;
- at least 2 users say they would be disappointed if access disappeared.

Iterate if:

- lawyers like the concept but only use CNR import once;
- readiness output is useful but too slow, too noisy, or too hard to trust;
- users want the workflow but refuse to upload documents;
- users will pay only after more security and data-retention clarity.

Pause or pivot if:

- lawyers do not provide real CNRs or documents after demos;
- readiness packets do not save time or catch risk;
- users recheck everything manually and report no trust improvement;
- no one will pay even after a successful hearing-prep use case;
- adoption depends on high-touch custom setup for every matter.

### 14.4 Retention Metrics That Matter

Do not optimize for vanity metrics.

Weak metrics:

- total uploaded documents;
- total AI queries;
- total imported matters;
- demo signups;
- generic "AI answer quality" ratings.

Strong metrics:

- matters with reviewed obligations;
- matters with proof linked before hearing;
- active matters with change signals reviewed;
- readiness packets generated within 48 hours before hearing;
- source drawer opens per packet;
- user edits accepted into the matter graph;
- repeat use across multiple hearings for the same matter;
- conversion from pilot to paid plan.

### 14.5 Pricing And Business Model Hypotheses

Initial pricing should test willingness to pay, not maximize revenue.

Suggested beta price tests:

- Solo: ₹999-₹2,999/month, with matter/import limits.
- Small chamber: ₹5,000-₹15,000/month, with 3-10 users and shared matters.
- Usage guardrail: include a fair monthly allowance for provider calls; charge or throttle heavy background refresh separately.

Avoid:

- unlimited background refresh at low price;
- custom enterprise pricing before the workflow is proven;
- free beta with no conversion date;
- per-feature pricing that makes the core readiness loop confusing.

Preferred model:

```text
SaaS subscription + included provider allowance + paid overage for heavy court-data usage.
```

Services-assisted onboarding is acceptable for beta only if it teaches product patterns. It must not become the operating model.

### 14.6 GTM Learning Plan

Start founder-led.

Best early channels:

- direct outreach to known litigators and small chambers;
- local bar association relationships;
- WhatsApp demos shared by trusted lawyers;
- practical demos around one real upcoming hearing;
- referral from one lawyer to another after a concrete saved-risk story.

Do not start with:

- broad paid ads;
- content marketing about "AI legal OS";
- enterprise procurement;
- national legal conference booths before there is a repeatable demo story.

The first growth loop should be:

```text
lawyer uses readiness before hearing
-> catches risk or saves prep time
-> shares with chamber/junior/peer
-> imports more matters
-> matter memory compounds
```

### 14.7 Trust, Privacy, And Data-Retention Readiness

Before paid beta, OmInsights needs a clear trust stance.

Required product/policy decisions:

- who owns uploaded documents and generated outputs;
- provider raw snapshots follow the default 90-day TTL unless provider terms require shorter retention;
- whether legal matter data is used for model training; default should be no;
- retention and deletion policy for beta users;
- export policy for users who leave;
- role-based access inside a chamber;
- audit logs for document access and AI-generated actions;
- breach-response contact and process;
- DPDP-facing privacy notice and consent/authority language;
- provider terms review for storing, displaying, caching, or transforming court and judgment data.

Beta data isolation:

- beta matter data is stored in the same MongoDB collections as production data, scoped by `business_id`;
- no beta matter content is used for model training or fine-tuning;
- document embeddings are stored in the standard `document_chunks` collection, scoped by `business_id`;
- deleting a beta business deletes all matter, timeline, obligation, snapshot, and document data for that `business_id`;
- Context Engine session memory and summaries for beta users follow the same Redis TTL and MongoDB retention as production;
- provider raw snapshots follow a 90-day TTL by default for beta and production, unless provider terms require a shorter retention period;
- retained normalized matter data must be source-linked but should not require permanent storage of raw provider payloads.

Required product behavior:

- no secrets or provider tokens in logs;
- no raw privileged document text in error messages;
- source-linked outputs by default;
- visible uncertainty states;
- delete beta data on request;
- preserve tenant/user/matter isolation in every retrieval and memory path.

## 15. Positioning

Avoid:

- "AI lawyer"
- "Legal OS"
- "case management software"
- "draft anything"

Use:

- "Prepare every matter for the next hearing."
- "Turn CNRs, orders, and your case file into verified next actions."
- "A source-linked readiness workspace for Indian litigation."
- "Know what changed, what is pending, and what is missing before court."
- "Know what changed, what's pending, and what's missing before you walk into court."

## 15.1 Provider API Latency Reference

Validated 2026-05-03 from live proof calls and public documentation.

### eCourtsIndia

| Endpoint | Latency | Notes |
|----------|---------|-------|
| Case Detail (CNR) | 2-5s | Synchronous. Live proof returned 25 timeline events + 10 orders. |
| Case Search | 2-5s | Synchronous. |
| Case Refresh | **5-10 min (async)** | Trigger-and-poll, not synchronous. Do not block user on this. |
| Order + AI Summary | 5-15s | LLM processing. Expensive paid path; keep out of default import/sync/readiness and prefer uploaded PDFs. |
| Cause List Search | 1-3s | Pre-indexed. |

Key finding: refresh is async. CNR import should use cached case detail (fast). Refresh is a background operation.

### Indian Kanoon

| Endpoint | Latency | Notes |
|----------|---------|-------|
| Search | 1-3s | Live proof returned 10 results. |
| Document Fetch | 1-2s | Full text + citations. |
| Fragment Search | 0.5-1s | ₹0.05/call. Suitable for RAG pipeline. |
| Document Metainfo | 0.5-1s | ₹0.02/call. Metadata only. |

All endpoints synchronous. Fast enough for real-time Ask AI tool execution within CE's 18s tool budget.

### Timeout Settings

- eCourtsIndia: 15s default is correct for case detail/search. Refresh needs async pattern.
- Indian Kanoon: 10-15s is sufficient.
- Neither provider should be called synchronously from a user-blocking UI path that expects sub-2s response.

## 16. Strategic Conclusion

The market is crowded at the surface level. Many products already claim case tracking, eCourts sync, hearing prep, order summaries, reminders, client updates, and AI drafting.

OmInsights should therefore compete one level deeper:

1. provider-neutral court import;
2. private matter memory;
3. verified source graph;
4. first-class obligation lifecycle;
5. change intelligence as the daily surface;
6. visible AI uncertainty and human verification;
7. readiness packet with review gates;
8. matter-scoped AI over verified data;
9. firm memory that compounds over time.

The first product should feel simple:

```text
Paste CNR.
Link your documents.
Prepare for next hearing.
```

The system underneath should be deep:

```text
Court data + private file + reviewed actions + source-linked AI = matter readiness moat.
```

### 16.1 Honest Recommendation

Iterate into beta, but only inside the narrow readiness wedge.

Do not scale GTM until the product proves:

- lawyers import real active matters;
- lawyers link private documents;
- lawyers trust source-linked readiness enough to use it before hearings;
- lawyers pay or commit to pay;
- lawyers return across multiple hearings.

The product is not yet PMF. It is a strong, testable wedge.

### 16.2 Investor Lens

Why a top-tier investor might care:

- India legal work is large, fragmented, document-heavy, and increasingly digitized;
- eCourts and legal data APIs make a structured legal workflow more feasible now than a few years ago;
- OmInsights already has a cross-service AI workbench foundation rather than only a landing page;
- the private matter memory and reviewed obligation lifecycle could become a defensible intelligence layer.

Why a top-tier investor would still hesitate:

- no paid retention proof yet;
- no clear repeatable ICP proof yet;
- legal AI trust risk is high;
- surface market is crowded;
- Indian SMB legal SaaS sales can be slow and low-ARPA;
- no demonstrated distribution wedge yet.

Investor-readiness threshold:

- 10+ active beta lawyers;
- 100+ real matters imported;
- 30+ readiness packets generated;
- at least 5 paid customers or signed LOIs;
- at least one concrete "OmInsights caught this before hearing" story;
- evidence of weekly repeat use in hearing-heavy periods.

Until then, tell the story as disciplined beta validation, not as proven PMF.

### 16.3 The Core Question

The real question is not whether this is impressive technology, but whether it becomes a must-pay workflow for a painful, repeated professional job.

### 16.4 Three Structural Survival Risks

These are not feature gaps. They are survival conditions for the moat thesis to compound. Future agents must treat these as design constraints, not backlog items.

#### Cold Start Friction (Risk A)

The moat requires lawyers to review obligations, link documents, and tag proof. But if the first experience feels like data entry before payoff, the compounding cycle never starts.

**Constraint:** The CNR import itself must surface at least one surprising insight before the lawyer does any manual work. Zero-effort value from provider metadata alone. The obligation review labor should feel like upgrading an already-useful system, not bootstrapping a blank one.

**Test:** If a lawyer pastes a CNR and sees nothing actionable until they link documents and review obligations, the cold start is too heavy.

#### Junior vs. Senior Disconnect (Risk B)

In Indian litigation, the senior counsel decides what tools to adopt and pays. The junior/clerk does the daily file maintenance. If the daily obligation-tagging labor falls to juniors who see no personal time-savings, adoption stalls internally.

**Constraint:** Price to the senior (they hold budget). Design the daily UX so the junior's experience feels like their existing work made visible and trackable, not extra data entry for an AI system. The readiness packet is the senior's consumption surface; the obligation/document/proof workflow is the junior's production surface framed as a task list.

**Test:** If a junior associate describes the product as "extra work I do so the system can generate a report for sir," adoption will die at the firm level.

#### False Negatives (Risk C)

The plan correctly solves hallucinated confidence. But the biggest hidden liability is a false negative: the AI silently fails to extract a critical deadline from a blurry PDF, and the lawyer trusts a "clean" readiness packet. One incident destroys trust permanently.

**Constraint:** The product must never imply completeness. It must report what it could not read alongside what it found. Coverage confidence alongside extraction confidence. "N obligations found. Source coverage: X%. Review the original order for completeness."

**Test:** If a readiness packet can show zero warnings while a linked order PDF had unreadable pages, the false-negative risk is unmitigated.

### 16.5 Locked Layer 2 Product Contracts

Layer 2 is the operational-memory layer. It must turn court orders and lawyer records into reviewable obligations without pretending to be official court truth or autonomous legal judgment.

Locked contracts:

1. Timeline source coverage is internal multi-flag state:
   - `has_order`
   - `has_note`
   - `has_linked_docs`
   A hearing can have all three. UI should show one simple primary indicator and push detail into a drawer.

2. Every readiness packet must show a coverage sentence:

   ```text
   Based on 3 orders analyzed out of 15 hearings. 2 orders have no PDF.
   ```

3. Provider `purpose_of_hearing` strings are hints only. They do not create obligation candidates. If there is no order, the product prompts the lawyer to add a note.

4. Hearing notes are user-authored records:
   - `source_type=user_manual`
   - `trust_state=user_verified`
   They are trusted as "your note says," not "the court record says."

5. Layer 2 V1 extracts obligations from linked order PDFs only. Hearing notes are context, not extraction targets, until post-beta.

6. Candidate confidence is label-based and config-driven:
   - `>=0.75`: candidate
   - `0.60-0.75`: needs careful review
   - `<0.60`: cannot determine
   Numeric confidence should not be shown to lawyers.

7. Obligation state is four-dimensional:

   ```text
   review_status:    unreviewed | verified | edited | dismissed | cannot_determine
   lifecycle_status: open | in_progress | completed | superseded
   proof_status:     no_proof | proof_linked | proof_linked_unprocessed
   relevance:        our_side | opponent_side | both | unknown
   ```

8. Imported matter setup must capture the exact court-listed party or parties represented by the lawyer. CE extracts `responsible_party`; BS maps it against `representation_context` first and uses `client_role` only as a manual-matter fallback. UI groups tasks as `Your side`, `Opposite side`, and `Both/unclear`.

9. Proof linking means lawyer-linked evidence, not automatic compliance. Packet copy must say `proof linked`, not `complied`, unless the lawyer marks lifecycle status as completed.

10. Dismissed candidates are hidden from active views but retained and restorable.

11. `cannot_determine` exists at two levels:
    - source-level for unreadable/low-coverage documents or pages;
    - candidate-level for ambiguous legal language.

12. Beta must measure false negatives with a lightweight packet prompt:

    ```text
    Did we miss anything important?
    ```

Do not build in Layer 2 V1:

- role-gated senior/junior verification workflow;
- related-matter graph;
- automatic supersede detection;
- proof-content validation;
- AI feedback loop from review notes;
- cross-matter intelligence;
- extraction from hearing notes.

## 17. Revision History

| Date | Version | What changed | Why |
|------|---------|--------------|-----|
| 2026-05-03 | 1.0 | Created legal matter readiness strategy. | Capture research-backed product thesis and phased build plan. |
| 2026-05-03 | 1.1 | Elevated verified obligation lifecycle, change intelligence, and visible AI uncertainty as first-class moat primitives. | Follow-up competitor validation showed hearing prep, compliance reminders, CNR sync, and broad AI workspaces are already publicly claimed by competitors. |
| 2026-05-03 | 1.2 | Added concise provider capability learnings for eCourtsIndia and Indian Kanoon. | Capture Phase 0 live proof learnings and clarify how each API can be leveraged without making providers the moat. |
| 2026-05-03 | 1.3 | Added brutal validation assessment, ICP focus, beta boundaries, pricing/GTM hypotheses, decision gates, trust readiness, and provider-decision updates. | Turn the strategy into a build-and-beta reference that separates current truth from future upside and prevents generic legaltech drift. |
| 2026-05-03 | 1.4 | Added beta onboarding, beta data isolation, per-lawyer capture template, readiness generation budget, and obligation extraction acceptance thresholds. | Make beta execution measurable and prevent technically impressive but unusable or untrusted workflows. |
| 2026-05-03 | 1.5 | Locked Phase 0 and Phase 1 beta foundation, added tested APHC import evidence, current UI trust labels, and what remains for Phase 2/beta. | Reflect the implemented and browser-tested reality so future agents do not treat completed Phase 0-1 work as speculative or confuse UI-derived labels with full provenance. |
| 2026-05-03 | 1.6 | Added AP/Telangana 5+ CNR validation matrix and marked the final Phase 0-1 provider smoke set complete. | Lock the first MVP geography around AP/Telangana evidence before lawyer demos while keeping live provider validation out of automatic CI. |
| 2026-05-04 | 1.7 | Added the smart-court-clerk framing and Pre-Phase 3 readiness-input sequence. | Keep the beta story simple while making clear that refresh, document roles, proof links, and hearing notes are packet inputs, not scattered features. |
| 2026-05-04 | 1.8 | Added the aha-moment risk register and cross-cutting platform risk posture. | Make the readiness strategy honest about extraction, refresh, uncertainty, provider, privacy, cost, and CE/MCP failure risks before Phase 3. |
| 2026-05-04 | 1.9 | Added additional operational risks for sparse first imports, stale obligations, related CNRs, CE latency, source conflicts, provider corrections, and document-role mistakes. | Cover early-beta lifecycle and UX trust risks that are not purely AI/provider/platform failures. |
| 2026-05-07 | 2.0 | Refreshed current truth, added future-agent business validation rules, added business/PMF/GTM risk register, and tightened decision gates around paid beta behavior. | Keep future agents focused on legal matter readiness as a must-pay repeated workflow, not generic legal AI or broad platform ambition. |
| 2026-05-09 | 2.1 | Added Section 16.4: Three Structural Survival Risks (cold start friction, junior/senior disconnect, false negatives). Added Layer 1 hardening completion note. | These are survival conditions for the moat thesis identified through strategic review. Layer 1 Court Truth is now fully hardened with replay architecture, idempotent pipeline, async PDF downloads, auto-project binding, and timeline-document linking. |
| 2026-05-10 | 2.2 | Locked Layer 2 product contracts for source coverage, confidence bands, orthogonal obligation state, proof semantics, relevance grouping, and beta false-negative feedback. | Prevent CE obligation extraction from becoming a noisy AI queue and keep Layer 2 focused on reviewed operational memory for Indian litigation workflows. |
| 2026-05-10 | 2.3 | Added production trust pass learnings: alias-driven eCourts normalization, rich business-on-date timeline enrichment, hard-delete matter lifecycle, and additive MCP tool seeding. | Prevent trust-breaking UI gaps, sample-CNR overfitting, ghost matter records, false status signals, and vertical-specific platform regressions before Layer 2 review. |
| 2026-05-10 | 2.4 | Updated Layer 1 production posture: legal order PDF downloads now use FIFO SQS and a dedicated worker Lambda in AWS, with local daemon threads only as a dev convenience. | Close the last production gap between import metadata and stored matter documents before Layer 2 extraction depends on source-linked PDFs. |
| 2026-05-12 | 2.5 | Updated current implementation state for Layer 2 obligation extraction, Obligation Intelligence V1, Readiness Augmentation V1, brief-first Preparation UX, and configured MCP seed/cache activation. | Prevent future agents from treating built golden-path work as speculative Phase 2/3 scope while preserving the remaining release, scale, and beta-validation gates. |
