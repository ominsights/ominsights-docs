# Business Mode Readiness Plan

Status: Phase 2.5 core implemented; payments and full team RBAC deferred
Version: 0.4
Last updated: 2026-05-05
Audience: OmInsights product, engineering, AI agents, and release reviewers
Scope: Admin Portal UI, Business Service, legal vertical matter readiness, entitlement enforcement, usage accounting, rate limits, and payment integration

This document is not a playbook or LLD. It captures the Business Mode product plan, current implementation status, and remaining payment/team-access work before Phase 3 expands CE-heavy usage. Architecture laws remain in:

- `.ai-playbooks/ui-playbook.md`
- `.ai-playbooks/ui-agnostic-shell-lld.md`
- `.ai-playbooks/ui-vertical-depth-lld.md`
- `.ai-playbooks/bs-playbook.md`
- `.ai-playbooks/bs-agnostic-core-lld.md`
- `.ai-playbooks/bs-vertical-depth-lld.md`

Do not treat this document as implementation approval. Use it for review, sequencing, and acceptance criteria. Update playbooks only after implementation discovers a durable rule or debt item that belongs there.

## 1. Executive Decision

OmInsights should add Business Mode before moving into Phase 3.

Business Mode means the product can safely answer:

```text
What plan is this business on?
What can this business use?
How much has it used?
When should the UI ask for upgrade?
When must the backend say no?
How does payment change access?
How do we protect AI margins without lowering answer quality?
```

The pricing and enforcement strategy should be tied to the legal vertical wedge:

```text
Matter readiness for Indian lawyers.
```

OmInsights should not position as another AI legal chat, research chatbot, or Manupatra/SCC replacement. The paid promise should be:

```text
Walk into the next date prepared, with your matter documents, facts, obligations, and source-linked packet organized.
```

The key product distinction:

- Competitors sell isolated AI research, drafting, or case-management features.
- OmInsights sells a matter-readiness workflow that compounds around the lawyer's own active matters.

## 2. Locked Product Principles

### 2.1 Price By Value, Not Fear

Indian lawyers are price-sensitive, but the product should not race to the bottom. If OmInsights catches a missed direction, prepares a matter packet, or saves hours before a hearing, it creates real professional value.

Therefore:

- Do not price so low that economics break.
- Do not price so high that solo and small-chamber lawyers cannot test it.
- Keep the first paid plan accessible, but make Professional the aspirational core plan.

### 2.2 Gate Volume And Features, Not Trust

All plans must receive the same core answer-quality standard on the main query path.

Do not make Free or Starter users feel the product is less accurate. Users will not understand model-tier differences; they will only decide whether OmInsights is trustworthy.

Gate:

- active matter count;
- AI action volume;
- packet generation;
- exports;
- storage;
- custom tools;
- cross-matter memory;
- team seats;
- support and priority processing.

Do not gate:

- source grounding discipline;
- safe legal disclaimers;
- citation/source visibility where available;
- core matter-readiness trust surfaces.

### 2.3 Use Concrete User-Facing Limits

Do not expose opaque credits as the main user-facing unit.

Users should see concrete counts:

- AI actions;
- active matters;
- linked documents;
- hearing packets;
- exports;
- storage;
- team members.

Business Service may use internal cost units for margin control, token accounting, OCR accounting, and abuse detection. Those units should stay behind the product UI unless a later plan explicitly exposes them.

### 2.4 Make The Matter Gate The Upgrade Trigger

The Free plan should be useful enough to create dependency, but it should be structurally limited to one real active matter.

The primary upgrade prompt should be:

```text
Add another active matter.
```

or:

```text
Generate the court-ready matter packet for this next date.
```

The product should not rely on generic "you used too many queries" prompts as the main conversion moment.

### 2.5 Payments Come After Entitlements

Do not wire Razorpay first.

The build order is:

1. Plan model.
2. Entitlement model.
3. Usage ledger and cost accounting.
4. Enforcement on expensive operations.
5. UI meters and upgrade moments.
6. Payment checkout, webhooks, invoices, and subscription state.

If the backend cannot say "no" deterministically, payment integration only creates revenue while leaking cost.

### 2.6 Do Not Punish Healthy Usage

A paying user who uses 100 percent of the limits they purchased is a successful user, not a margin problem.

Internal cost controls must protect the company from abuse, plan mispricing, and aggregate margin drift. They must not silently degrade or throttle an individual paying customer who is still within the published plan limits.

Rules:

- Never reduce answer quality for a user because they are expensive inside their allowed plan.
- Never use hidden cost units to create surprise user-facing limits.
- If aggregate margin is bad, fix plan packaging, limits, or pricing at the next pricing review gate.
- If a single account shows suspicious sharing or automation, handle it through abuse detection, seat policy, and support review, not silent model degradation.

### 2.7 Own-Data Access Is Sacred

Legal users must never feel that OmInsights is holding their matter files hostage.

If a subscription downgrades, expires, is cancelled, or payment fails after grace:

- all user-created data remains readable;
- all user-owned documents remain accessible for viewing and export;
- AI-generated outputs already created remain readable, even if export is plan-gated;
- KB entries above the current plan limit remain readable, with creation/editing blocked until the user is inside limits;
- no user data is deleted solely because the plan changed;
- creation of new over-limit objects is blocked;
- paid workflow actions are paused;
- matters above the plan limit become inactive/read-only unless the user reactivates them inside the current limit;
- the user must be able to choose which matters remain active after downgrade.

Deletion policy for inactive accounts, if ever introduced, must be explicit, slow, notified, and separately approved before implementation.

## 3. Current Repo Reality

Business Mode core is implemented as of 2026-05-05. The shipped layer is ready for payment integration, but Razorpay, GST invoicing, full team RBAC, and pricing analytics remain intentionally out of scope.

Implemented:

- server-owned plan catalog with MongoDB override and code fallback;
- `SubscriptionRecord` with `free`, `active`, `past_due`, `cancelled`, and `expired` states;
- `AccessGrant` for beta, founding, trial, coupon, and support overrides;
- entitlement snapshot and usage APIs;
- immutable usage events, usage summaries, reset labels, and config-driven cost units;
- MongoDB-backed plan-aware rate limits, isolated behind a repository so Redis/Valkey can replace it later;
- route guards for query, upload/storage, legal matter creation/import, hearing packet generation, custom-tool publishing, and KB creation;
- AI export action key and limits for the future Phase 3 export route;
- non-destructive downgrade semantics: over-limit matters become `inactive_over_limit`, KB entries become inactive/readable, and user-owned data is not deleted;
- RBAC-ready fields and scope plumbing: `user_id`, `user_role`, nullable `granted_to_user_id`, `seats`, and `team_seats`;
- Admin Portal subscription settings, usage meters, public plan catalog, dashboard/settings plan summaries, and contextual upgrade prompts.

Backward-compatibility that remains:

- legacy `Business.plan` still acts as a paid-plan fallback while older business records are migrated;
- Business Service still maps effective Business Mode plans into CE/tool tiers for existing query and tool-catalog contracts.

Deferred intentionally:

- Razorpay checkout, webhook verification, payment records, refunds, dunning, and annual upgrade credits;
- GSTIN capture and invoice/receipt surface;
- explicit `business_memberships`, `business_seat_assignments`, and `matter_access_policies` collections;
- one-active-AI-generation-per-seat enforcement;
- user-selected downgrade matter choice UX;
- dedicated operational cost dashboard, funnel analytics, and 90-day pricing review dashboard.

## 4. Target Plans

Use these plans for implementation planning unless product review changes them.

| Plan | Price | Primary buyer | Product job |
|------|-------|---------------|-------------|
| Free | INR 0 | evaluator | Experience one real matter-readiness loop |
| Starter | INR 399/month or INR 3,999/year | solo lawyer testing paid value | Run a few active matters without committing to the full practice plan |
| Professional | INR 899/month or INR 8,999/year | main solo/small-chamber buyer | Run regular matter readiness for active practice |
| Chambers | INR 2,499/month or INR 24,999/year | 2-5 lawyer chamber | Shared matter workspace and heavier usage |
| Enterprise | Custom | larger firms/institutions | negotiated seats, support, compliance, and integrations |

### 4.1 Entitlement Table

| Entitlement | Free | Starter | Professional | Chambers | Enterprise |
|-------------|------|---------|--------------|----------|------------|
| Active matters | 1 | 3 | 25 | 100 | Custom |
| AI actions | 8/day | 150/month | 750/month | 2,500/month | Custom |
| Hearing packets | 1/month | 3/month | 20/month | 75/month | Custom |
| Linked documents | 10 | 50 | 250 | 1,000 | Custom |
| Storage | 500 MB | 2 GB | 10 GB | 30 GB | Custom |
| KB entries | 3 active, existing readable | 10 | 50 | 200 | Custom |
| Own-document export | Always available | Always available | Always available | Always available | Always available |
| AI-generated output export | View-only | 5/month | 50/month | 200/month | Custom |
| Custom tools | 0 | 0 | 3 | 10 | Custom |
| Team seats | 1 | 1 | 1 | 3 included | Custom |
| Cross-matter memory | No | No | Yes | Yes | Yes |
| Priority queue | No | No | Standard paid queue | Priority queue | SLA-backed |
| Support | Self-serve | Email | Priority email | Priority + onboarding | Dedicated |

KB limits are listed from day one to avoid retroactive surprise after beta. Existing KB entries above a downgraded plan limit become readable/inactive, not deleted.

### 4.2 Internal Cost Units

UI should show action counts. Business Service should also record internal cost units so margins can be protected without confusing users.

Initial configurable internal weighting proposal:

| User-facing action | Internal cost-unit guidance |
|--------------------|-----------------------------|
| Short AI question | 1 unit baseline |
| Matter-scoped question with linked documents | 2 units baseline |
| Long document analysis | 2-4 units based on pages/tokens |
| Hearing packet generation | 5 units baseline |
| Export generation | 1 unit plus storage/output cost |
| OCR-heavy upload | separate ingestion cost event |

These weights are calibration placeholders until Phase 3 token, OCR, and packet-generation behavior is measured. Cost units are not a billing promise. They are operational telemetry and guardrails.

Cost-unit governance:

- Use cost units for aggregate margin analysis, abuse detection, pricing review, and plan design.
- Do not expose cost units as the primary UI limit.
- Do not throttle or degrade an individual paying account within its published plan limits based only on cost-unit burn.
- Store cost-unit weights in plan/action configuration, not route-level constants.
- Emit cost-unit telemetry with action keys so pricing can be corrected without rewriting entitlement logic.

### 4.3 Configurable Plan Values

Plan values must be configuration/data, not hardcoded constants scattered through routes or UI components.

P0 requirements:

- plan codes, limits, and action keys are owned by Business Service;
- UI fetches plan catalog and entitlement snapshots from Business Service;
- Free daily actions, packet counts, matter counts, and storage limits can be changed without changing Angular code;
- implementation can support future A/B or cohort pricing without editing every enforcement point;
- entitlement checks use action keys such as `query`, `create_legal_matter`, `generate_hearing_packet`, `export_matter_packet`, `upload_document`, and `publish_custom_tool`.

The entitlement system should support action keys before every action exists in product UI. This lets Business Mode be ready for Phase 3 matter-readiness features without creating brittle legal-specific plan branches in core.

## 5. User Flows

### 5.0 Five-Minute First-Value Flow

The acquisition hook is not the full matter-readiness loop. The first five minutes must show a lawyer that OmInsights is different before they complete full setup.

Target first-value flow:

```text
User signs in
  -> uploads or selects one document
  -> asks one matter/document question
  -> receives a source-grounded answer with document references
  -> sees a prompt to turn this into an active matter for next-date readiness
```

Acceptance rule:

```text
A new user can experience core value within 5 minutes of first login without completing full matter setup.
```

Matter readiness is the retention loop. Source-grounded document understanding is the first wow moment.

### 5.1 Free Evaluation Flow

```text
User registers as legal business
  -> creates or imports first matter
  -> links documents
  -> asks matter questions
  -> generates first readiness packet
  -> sees usage and preparation value
  -> hits second-matter or packet limit
  -> upgrade prompt explains the exact blocked action
```

Upgrade message:

```text
You can keep this matter. Upgrade to add another active matter and generate more readiness packets.
```

### 5.2 Professional Conversion Flow

```text
User opens a matter before next date
  -> tries to generate another source-linked packet
  -> Business Service checks entitlement
  -> UI shows packet-specific upgrade prompt
  -> user selects Professional
  -> Razorpay checkout
  -> webhook activates subscription
  -> UI refreshes entitlement snapshot
  -> packet generation resumes
```

### 5.3 Payment Failure Flow

```text
Recurring payment fails
  -> subscription becomes past_due
  -> 7-day grace period starts
  -> user keeps paid access during grace
  -> reminders sent
  -> retry succeeds: subscription active
  -> retry fails after grace: downgrade to Free access
  -> data preserved, paid features paused
```

### 5.4 Annual-First Payment Flow

For Indian solo practitioners and chambers, annual payment should be treated as a first-class path, not a backup path.

Expected reality:

- many professional tools in India are purchased or approved annually;
- chambers may prefer one invoice and one renewal date;
- annual Professional at INR 8,999 can be easier to justify than a monthly mandate;
- recurring UPI/card mandates can fail or create friction.

```text
User chooses annual plan
  -> pays through Razorpay checkout, UPI, card, or payment link
  -> payment record created
  -> subscription period set for 12 months
  -> renewal reminders sent before expiry
```

Do not require recurring mandate setup as the only paid path.

Annual policy:

- renewal reminders: 30 days, 14 days, 7 days, 1 day before expiry;
- renewal grace: 14 days after annual expiry before downgrade;
- upgrade credit: unused annual value applies to the upgraded plan;
- cancellation: access remains until period end unless refund is approved;
- refund default: pro-rata refund minus one consumed month and payment-provider charges, subject to written refund policy;
- GST invoice: collect GSTIN when provided and issue a usable tax invoice or provider-backed equivalent.

### 5.5 Downgrade And Expiry Flow

```text
Paid plan expires or user downgrades
  -> Business Service computes current plan limits
  -> all matters/documents/sessions remain readable
  -> over-limit matters become inactive/read-only
  -> user chooses which matters stay active
  -> exports of user-owned data remain available
  -> new paid actions are blocked until plan is renewed or limits are reduced
```

The downgrade UX must be calm and explicit. It should never surprise a lawyer on the morning of a hearing.

### 5.6 Churn Save Flow

Voluntary churn needs a product flow, not only a cancel button.

```text
User opens cancel
  -> sees current data and upcoming matter value
  -> chooses reason
  -> can pause for 1 month
  -> can cancel at period end
  -> receives reactivation path if they return within 60 days
```

Required save mechanisms:

- one-month pause option for monthly plans;
- cancel reason capture;
- "between matters" reason maps to pause recommendation;
- reactivation offer for returning users within 60 days, preserving prior rate only when product approves it;
- usage-based reminder before cancellation if upcoming matter dates exist.

### 5.7 Multi-Device And Seat-Sharing Flow

Indian lawyers commonly use phone in court, laptop in office, and sometimes tablet at home. Do not punish normal multi-device behavior.

Policy:

- allow unlimited registered devices per seat;
- allow one active AI-generating session per seat at a time;
- read-only browsing can happen across devices;
- if two people generate AI from the same seat concurrently, queue or show a seat-upgrade prompt;
- Chambers includes 3 seats because account sharing is predictable in 2-5 lawyer practices.

This creates a natural team-seat upgrade trigger without making the solo lawyer's phone/laptop workflow painful.

## 6. Business Service Plan

Business Service owns the source of truth for business plan, subscription state, usage, entitlement decisions, payment records, and billing-facing APIs.

### 6.1 New Core Models

Proposed models:

- `PlanCode`: `free`, `starter`, `professional`, `chambers`, `enterprise`
- `SubscriptionStatus`: `free`, `active`, `past_due`, `cancelled`, `expired`
- `PlanConfig`: immutable plan definition and limits
- `EntitlementSnapshot`: resolved current access for a business
- `UsageCounter`: current-cycle user-facing counters
- `UsageEvent`: immutable usage ledger event
- `InternalCostEvent`: token/OCR/storage/margin telemetry
- `PaymentRecord`: provider payment/invoice state
- `SubscriptionRecord`: subscription lifecycle and provider references
- `AccessGrant`: optional temporary beta, trial, coupon, or founder access override with explicit expiry
- `PlanVersion`: versioned plan catalog/cohort identifier for pricing experiments and grandfathering
- `DeviceSessionPolicy`: seat/concurrent AI-session policy metadata

### 6.2 New Services

| Service | Responsibility |
|---------|----------------|
| `PlanService` | Return plan catalog and resolve plan config |
| `EntitlementService` | Decide if a business can perform an action |
| `UsageService` | Record usage events and return usage snapshots |
| `BillingService` | Subscription lifecycle, invoices, grace periods |
| `PaymentService` | Razorpay checkout, verification, and webhook processing |
| `RateLimitService` | Plan-aware request throttling backed by Redis/Valkey |

### 6.3 New Repositories

| Repository | Data |
|------------|------|
| `SubscriptionRepository` | subscription records by `business_id` |
| `UsageRepository` | durable usage events and cycle rollups |
| `PaymentRepository` | payment records, invoices, webhook idempotency |

Redis/Valkey should be used for fast counters and rate limits. MongoDB remains durable truth for billing records and usage rollups.

### 6.4 New Endpoints

All user-facing endpoints must derive `business_id` from auth state.

```http
GET  /v1/businesses/me/plans
GET  /v1/businesses/me/subscription
GET  /v1/businesses/me/usage
POST /v1/businesses/me/subscription/checkout
POST /v1/businesses/me/subscription/cancel
GET  /v1/businesses/me/subscription/invoices
POST /v1/webhooks/razorpay
```

Potential later endpoint:

```http
POST /v1/businesses/me/boosters/purchase
```

Booster packs should not be P0. They add complexity and can hide poor plan design.

### 6.5 Enforcement Points

P0 enforcement must cover:

- `POST /v1/query`
- document upload and ingestion trigger
- legal matter creation or import when it increases active-matter count
- hearing packet generation
- export generation
- custom-tool publish/enable

P1 enforcement should cover:

- session creation if it becomes an abuse vector;
- KB entries if storage/content limits require it;
- bulk operations;
- team-seat invite flows.

### 6.6 Rate Limits

Rate limits should protect service health and abuse. They should not be confused with plan value limits.

Initial proposal:

| Plan | Query burst | General API burst |
|------|-------------|-------------------|
| Free | 10/min | 30/min |
| Starter | 15/min | 50/min |
| Professional | 30/min | 100/min |
| Chambers | 60/min | 200/min |
| Enterprise | Custom | Custom |

Monthly/daily usage limits are entitlement counters. Per-minute limits are operational throttles.

## 7. Admin Portal UI Plan

UI remains thin. It renders entitlement snapshots and upgrade prompts returned by Business Service. It does not compute trusted entitlement state.

### 7.1 New Surfaces

| Surface | Location | Purpose |
|---------|----------|---------|
| Pricing page | public or authenticated upgrade route | explain plans and annual/monthly toggle |
| Subscription settings | owner settings | current plan, renewal, invoices, cancel |
| Usage meters | dashboard/settings and contextual surfaces | show active matters, actions, packets, storage |
| Upgrade modal | contextual | explain the blocked action and recommended plan |
| Payment result page | checkout return route | success/failure state and entitlement refresh |

### 7.2 Contextual Upgrade Moments

Best upgrade prompts:

- adding a second active matter on Free;
- generating another hearing packet;
- exporting a court-ready packet;
- enabling custom tools;
- inviting a teammate;
- exceeding storage/document limits.

Avoid generic prompts like:

```text
Upgrade for more AI.
```

Prefer action-specific prompts:

```text
Upgrade to Professional to generate more source-linked matter packets this month.
```

### 7.3 Legal Vertical UX Hooks

The legal vertical should surface Business Mode where the value is clearest:

- matter list: active matter count and locked add-matter state;
- matter detail: readiness packet limit and export limit;
- packet generation: upgrade prompt on hard limit;
- document linking: storage/document limits;
- post-hearing feedback: preparation/outcome survey.

### 7.4 UI Contract

Proposed subscription response shape:

```json
{
  "success": true,
  "data": {
    "plan": "professional",
    "status": "active",
    "renews_at": "2026-06-05T00:00:00Z",
    "entitlements": {
      "active_matters": { "used": 8, "limit": 25 },
      "ai_actions": { "used": 210, "limit": 750, "cycle": "monthly" },
      "hearing_packets": { "used": 4, "limit": 20 },
      "storage_bytes": { "used": 2147483648, "limit": 10737418240 },
      "custom_tools": { "used": 1, "limit": 3 }
    },
    "recommended_upgrade": null
  }
}
```

Proposed entitlement denial shape:

```json
{
  "success": false,
  "error": {
    "code": "ENTITLEMENT_LIMIT_REACHED",
    "message": "Your Free plan includes 1 active matter.",
    "action": "create_legal_matter",
    "current_plan": "free",
    "recommended_plan": "starter",
    "usage": { "used": 1, "limit": 1 }
  }
}
```

## 8. Payment Integration Plan

### 8.1 Provider Choice

Use Razorpay first for India:

- UPI and UPI Autopay;
- cards;
- netbanking/eMandate;
- payment links;
- Indian checkout expectations;
- INR pricing;
- subscription and invoice support.

Do not design around Stripe for the India-first launch. Keep the payment adapter boundary clean enough to support another provider later.

### 8.2 Subscription States

```text
free -> active -> past_due -> cancelled -> expired
```

Rules:

- `free`: permanent unpaid plan.
- `active`: paid access is valid.
- `past_due`: payment failed, grace period active.
- `cancelled`: user cancelled, access continues until period end.
- `expired`: paid period ended, access downgraded to Free.

Do not overload `free` to mean a temporary trial. If product wants a 14-day Professional trial or beta Pro access, model it as an `AccessGrant`:

```json
{
  "grant_type": "trial",
  "plan_code": "professional",
  "starts_at": "2026-05-05T00:00:00Z",
  "expires_at": "2026-05-19T00:00:00Z"
}
```

When the access grant expires, the business falls back to its underlying subscription state, usually `free`.

### 8.3 Webhook Requirements

Webhook handling must be:

- signature verified;
- idempotent by provider event ID;
- safe on duplicate delivery;
- logged with sanitized provider metadata;
- able to repair subscription state from provider truth if a return-page redirect is missed.

### 8.4 Invoices And GST

GST handling is P0 for India B2B.

P0 should capture enough data for usable invoices:

- business legal name if provided;
- GSTIN if provided;
- billing address/state if provided;
- email;
- plan;
- amount;
- tax amount if applicable;
- provider payment ID;
- invoice/receipt URL or generated receipt reference.

If provider receipts are insufficient for buyer expectations, OmInsights must generate a simple compliant invoice PDF from stored billing data. This should not wait for a full accounting system.

## 9. Marketing And Psychology

### 9.1 Core Message

Use matter-readiness language:

```text
Know what changed, what's pending, and what's missing before you walk into court.
```

Avoid:

```text
AI lawyer
AI that replaces research platforms
Unlimited legal advice
```

### 9.2 Pricing Anchors

Professional should be framed as:

```text
Less than one small drafting fee per month.
```

Annual should be framed as:

```text
One payment. Twelve months of matter readiness.
```

Starter should be framed as:

```text
For your first few active matters.
```

### 9.3 Founding Offer

Recommended:

```text
Professional at INR 499/month for 12 months.
Renews at standard Professional pricing after the first year.
```

Do not offer a permanent 40-50 percent lifetime discount by default. It can damage pricing power before the product has enough retention data.

Founding cohort pricing is locked for the committed 12-month period regardless of standard pricing changes during pricing reviews. At renewal, it moves to the then-current standard price unless a new approved offer is applied.

### 9.4 Outcome Feedback Loop

After a hearing date or packet generation, collect lightweight feedback:

- Did this improve your preparation?
- Did it save time?
- Did it catch anything you would have missed?
- Did you reuse the packet?
- Would you pay for this for your next matter?

This becomes product validation and future marketing evidence. Treat it as first-party product signal, not vanity testimonial collection.

## 10. Risks And Mitigations

| Risk | What can go wrong | Mitigation |
|------|-------------------|------------|
| Entry price confusion | Starter becomes perceived as the real product and Professional feels expensive | Position Starter as single-lawyer/first-few-matters, make Professional the recommended plan |
| Race to bottom | Cheap Indian AI tools anchor users at INR 199-499/month | Sell matter readiness, packets, source links, and active-matter workflow rather than generic chat |
| Cost leakage | Long documents and repeated queries burn LLM/OCR/storage cost | Internal cost units, usage ledger, rate limits, packet limits, storage caps |
| Hidden throttling temptation | Heavy legitimate users are treated as bad users | Explicit rule: do not degrade paying users inside published plan limits |
| Trust loss | Lower-tier users receive weaker answers and blame the product | Same core answer-quality standard across plans |
| Opaque limits | Users resent credits or confusing units | User-facing action counts; internal-only cost telemetry |
| Payment friction | UPI/card mandate failures block conversion | Razorpay checkout, annual manual path, payment links, grace period |
| Annual billing surprise | Refunds/upgrades/renewal grace become ad hoc support fights | Annual-first policy with upgrade credit, renewal reminders, grace, and refund rules |
| Downgrade anger | Lawyers feel their matter files are held hostage after lapse | Readable/exportable data always preserved; over-limit items become read-only/inactive |
| Slow first value | Users abandon before matter-readiness setup completes | Five-minute source-grounded document answer before full matter setup |
| Seat sharing | Starter/Professional accounts are shared by chambers | Unlimited devices, one active AI generation per seat, Chambers seat upgrade path |
| Legal hallucination | AI generates unsupported legal claims | Source-linked outputs, trust states, review gates, disclaimers, no "legal advice" positioning |
| Regulatory/ethics issue | Marketing looks like advocate solicitation or client-facing legal advice | SaaS-to-lawyer positioning, no lawyer marketplace promise, careful public copy |
| Leaky enforcement | UI hides features but backend still allows actions | BS-side entitlement guard on every expensive/action endpoint |
| Plan drift | UI and BS use different plan assumptions | Plan catalog owned by BS, UI renders API plan metadata |
| Architecture bleed | Legal billing rules leak into core plan logic | Core entitlements stay vertical-neutral; legal actions are action keys, not core legal models |
| Wrong launch pricing | Early data shows Free, Starter, or Professional packaging is wrong | 90-day pricing review gate with predefined thresholds and allowed changes |

## 11. Implementation Phases

### Phase 2.5A: Entitlement Foundation

Goal: Business Service can resolve plan and entitlement state without payments.

Build:

- plan catalog in Business Service;
- subscription/entitlement models;
- usage event model;
- entitlement snapshot API;
- data-driven action-key registry;
- plan-version/cohort support for launch pricing changes;
- deterministic denial/error shape;
- tests for plan resolution and denial behavior.

Exit criteria:

- `GET /v1/businesses/me/subscription` returns current plan and limits.
- Business Service has a single source of truth for plan configs.
- UI can render usage from API without hardcoded plan tables.
- plan limit changes do not require Angular edits.

### Phase 2.5B: Usage And Enforcement

Goal: expensive actions are counted and guarded.

Build:

- Redis-backed fast counters;
- MongoDB usage events/rollups;
- enforcement for query, upload, legal matter count, packet generation, export, custom tools;
- downgrade/read-only semantics for over-limit data;
- one-active-AI-session-per-seat policy;
- rate-limit middleware or route-level limiter;
- operational logs for entitlement decisions.

Exit criteria:

- backend rejects over-limit actions even if UI is bypassed;
- denial response includes blocked action, current plan, usage, and recommended plan;
- usage events can be audited for a business and cycle.
- downgraded users can still read and export their own data.

### Phase 2.5C: UI Business Mode

Goal: user sees plan value and upgrade prompts in context.

Build:

- subscription settings page;
- usage meters;
- pricing/upgrade surface;
- contextual legal vertical prompts;
- five-minute first-value path;
- downgrade matter selection UX;
- pause/cancel reason UX;
- concurrent AI-session prompt;
- payment success/failure placeholder pages if payments are not wired yet.

Exit criteria:

- user can understand why an action is blocked;
- user can see current usage;
- legal matter and packet flows show upgrade moments without breaking the workflow.
- a new user can experience core value within five minutes without full matter setup.

### Phase 2.5D: Payment Integration

Goal: payment changes subscription state safely.

Build:

- Razorpay adapter;
- checkout creation;
- payment verification;
- signature-verified webhook;
- idempotent payment records;
- subscription state transitions;
- GSTIN capture and invoice/receipts surface;
- annual upgrade credit and renewal-grace behavior;
- grace-period handling.

Exit criteria:

- paid checkout activates the plan through webhook truth;
- duplicate webhooks are safe;
- failed payments enter grace state;
- cancellation preserves access through period end.
- annual users get renewal reminders, 14-day grace, and clear upgrade/refund treatment.

### Phase 2.5E: Launch Validation

Goal: confirm economics and willingness to pay before scaling.

Build:

- usage/cost dashboard for internal review;
- post-hearing feedback capture;
- founding offer cohort tracking;
- conversion funnel events;
- churn/cancel reason capture.
- 90-day pricing review dashboard.

Exit criteria:

- at least 10-20 real legal users run active matters through readiness;
- product can report packet generation, reuse, and willingness-to-pay signals;
- cost per active paid business is understood before broader launch.
- pricing review thresholds are evaluated before widening launch.

## 12. Pricing Review Gates

Pricing should be launched as a hypothesis with explicit review gates.

Run the first formal review 90 days after paid launch, then monthly until metrics stabilize.

| Metric | Warning threshold | Likely diagnosis | Allowed response |
|--------|-------------------|------------------|------------------|
| Free to paid conversion | Below 3 percent | Free too generous, paid value unclear, or first-value loop weak | tighten Free limit, improve upgrade moment, or add Starter launch offer |
| Starter to Professional conversion | Below 15 percent | Starter too complete or Professional value unclear | reduce Starter active matters/packets or strengthen Professional-only packet/export/memory value |
| Paid monthly churn | Above 8 percent | ongoing value loop is weak or users are between matters | add pause flow, matter-date reminders, reactivation path, and workflow retention fixes |
| ARPU at 6 months | Below INR 500/month | pricing or mix too low | raise Starter after launch cohort, push annual Professional, adjust Free/Starter gates |
| Support tickets about limits | Rising week over week | limits are confusing or downgrade is scary | improve usage copy, denial messages, and data-access explanations |
| Cost per paid account | above target margin for 2 cycles | plan packaging wrong or abuse sharing | adjust future plan limits/pricing, enforce seat policy, investigate abuse |

Do not change pricing reactively from one anecdote. Do not ignore month-one data if it is already showing the same failure repeatedly.

Pricing changes from review gates apply to new cohorts and future renewals unless explicitly approved otherwise. They must not change already-paid annual terms or committed founding-offer periods.

## 13. Acceptance Criteria

### Product

- Free users can complete one meaningful matter-readiness loop.
- New users can experience source-grounded value within five minutes.
- The main upgrade trigger is active matter or packet value, not generic query exhaustion.
- Professional is clearly positioned as the recommended working plan.
- Same core answer-quality standard applies across plans.
- A user who downgrades can still read and export their own data.
- User-owned uploaded documents are exportable on every plan.
- AI-generated output export is enforced separately from own-data export.
- KB entries above downgraded limits remain readable/inactive, not deleted.

### Backend

- Plan configuration is server-owned.
- Plan values are data/config driven and action-key based.
- Cost-unit weights are config driven, not hardcoded in route handlers.
- Entitlements are enforced server-side.
- Usage ledger records every counted action.
- Rate limits protect `/v1/query` and high-write paths.
- Payment webhooks are verified and idempotent.
- Subscription state changes are auditable.
- Subscription state distinguishes permanent Free access from temporary access grants.
- Internal cost units cannot silently throttle paid users within plan limits.

### UI

- UI never trusts local plan constants as authoritative.
- Usage meters come from Business Service.
- Hard limits show action-specific upgrade prompts.
- Legal vertical matter and packet flows degrade gracefully.
- Payment success/failure states refresh entitlement state from backend.
- Downgrade, pause, cancel, renewal, and concurrent-session states are understandable.

### Architecture

- UI still calls Business Service only.
- Business Service does not absorb AI orchestration.
- Legal-specific depth stays in vertical modules.
- Core entitlement logic is vertical-neutral and action-key driven.

## 14. Non-Goals

Not in the first Business Mode release:

- booster packs;
- referral program;
- reseller/channel billing;
- multi-provider payment abstraction beyond a clean Razorpay adapter boundary;
- full accounting system beyond usable GST invoice/receipt generation;
- enterprise SSO;
- self-hosted/private deployment packaging;
- plan-based degradation of legal answer quality;
- client-facing lawyer marketplace or advertising product.

## 15. Review Questions

Product review should explicitly decide:

1. Is Starter INR 399 the right entry plan, or should it be INR 299 for launch only?
2. Should Professional be INR 899 or INR 999?
3. Should Free allow 8 or 10 AI actions per day?
4. Should AI-generated output export remain view-only on Free, or should Free get a small monthly export allowance?
5. Should founding Professional be INR 499/month for 12 months?
6. Should annual payment be the primary default pricing display for Professional?
7. Which legal action should be the first hard-gated conversion trigger: second matter, packet generation, export, or document count?
8. Should KB active limits be Free 3, Starter 10, Professional 50, Chambers 200?
9. Should launch include a 14-day Professional trial, or only Free plus founding offer?
10. Is one active AI-generating session per seat the right account-sharing policy?
11. What 90-day pricing threshold would force a plan change rather than more marketing?

## 16. Source Notes

This plan was shaped by:

- current OmInsights playbooks and code reality;
- legal vertical matter-readiness strategy;
- public pricing and positioning checks for Indian legal AI/research tools including LegalDeskAI, Nyaya.ai, Indian Kanoon Prism, CaseMine, Manupatra, and SCC Online AI Pro;
- Razorpay subscription/payment-method capabilities for India-first payments;
- legal AI trust risks from public legal hallucination research and India legal AI adoption reporting.

Use current web checks before freezing launch pricing. Competitor pricing and payment-provider behavior can change.
