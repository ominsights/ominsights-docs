# OmInsights Beta Readiness Prep Checklist

Status: Founder checklist for pre-beta to beta readiness
Last updated: 2026-05-08
Audience: OmInsights founder, engineering, release reviewers, and future AI agents
Scope: company trust setup, India-first payment readiness, AWS/MongoDB infrastructure, code release gates, Legal vertical safety, AI/provider cost controls, and beta operations

This document is not an authoritative playbook or LLD. It is a practical readiness checklist for moving OmInsights from pre-beta toward controlled real beta. If this checklist uncovers durable architecture law, propose the rule separately for `.ai-playbooks/` and wait for explicit approval before promoting it.

## Founder Decision

Real beta means real lawyer data, not demo data.

OmInsights should enter beta as a serious India-first trust product, not a cool AI tool. Lawyers do not care whether the backend uses AWS, MongoDB, Bedrock, OpenAI, or another provider. They care whether matter data is safe, whether every readiness claim is source-linked, whether the product can delete or export data, whether it works before hearing, whether invoices are usable, and whether a real person is accountable when something breaks.

The first beta posture should be:

```text
Controlled India Legal beta -> real active matters -> source-linked readiness -> measured willingness to pay.
```

Do not launch broad public beta until the product can protect real matter data, explain uncertainty, and recover from operational failures without improvising.

## Current Repo Baseline

Use this checklist with the current OmInsights reality:

- Legal Phase 0 and Phase 1 are locked, and Pre-Phase 3 readiness inputs are built.
- Business Mode core is implemented, including plan catalog, entitlements, usage ledgers, rate limits, legal matter guards, hearing packet guards, usage meters, and non-destructive downgrade semantics.
- Payment work has moved beyond design in local/test-mode QA, but live Razorpay provider test-mode E2E is still required before enabling real money.
- The deterministic Legal readiness packet exists and records that CE and MCP are not invoked for the pre-Phase-3 packet path.
- CE/MCP Legal augmentation, matter-scoped Ask AI, stronger RBAC, beta deletion drills, provider cost tracking, and full production beta observability remain gates before broader beta.

Primary internal references:

- [OmInsights Docs README](../README.md)
- [India Legal Vertical Matter Readiness Implementation Plan](../verticals/legal/INDIA_LEGAL_MATTER_READINESS_IMPLEMENTATION_PLAN.md)
- [Business Mode Readiness Plan](../features/business-mode/BUSINESS_MODE_READINESS_PLAN.md)
- [Payment Architecture Gate Requirements](../features/payments/PAYMENT_ARCHITECTURE_GATE_REQUIREMENTS.md)
- [Testing And Production Hardening Playbook](./OMINSIGHTS_TESTING_AND_PRODUCTION_HARDENING_PLAYBOOK.md)
- [Environment And Secrets Map](./ENVIRONMENT_AND_SECRETS_MAP.md)
- [Security Patterns](./SECURITY_PATTERNS.md)
- [Legal Vertical Matter Readiness Strategy](../verticals/legal/LEGAL_VERTICAL_MATTER_READINESS_STRATEGY.md)

## Current Platform Readiness Verdict

As of the 2026-05-08 security/config audit, OmInsights is ready for controlled
paid/beta launch only after the remaining P0 gates below are completed. It is
not yet ready for a broad, hands-off public production launch.

| Dimension | Current Score | Current Judgment |
|---|---:|---|
| Controlled paid/beta readiness | 8.8/10 | Money paths, entitlement enforcement, secrets hygiene, and core docs are strong enough for founder-supervised beta after P0 closure. |
| Open production readiness | 7.8-8.2/10 | Live provider E2E, AWS account preflight, and post-deploy operational alarms still need proof before broader launch. |
| Security posture | 9/10 | No known secrets in code, docs, UI bundle, or startup logs after the audit; strict-profile startup validation is in place for BS, MCP, and FP. |
| Maintainability | 9/10 | Secrets map, security patterns, playbooks, and LLD references are current enough for future agents to onboard without re-discovering the same config story. |
| Vertical agnosticism | 9.5/10 | Payment and shell ownership stay core; Legal-specific validators and copy remain local to Legal. |

Verification snapshot:

| Check | Result |
|---|---|
| Business Mode and Legal focused tests | Run current focused suites before signoff; most recent pre-release sweep reported 203 passing focused tests |
| Angular production build | Pass, with one pre-existing SCSS budget warning on the workspace component |
| Secrets map completeness | Complete across OmInsights UI, Business Service, Context Engine, MCP Server, File Processing, shared logging, and AWS/CDK wiring |
| Security patterns | Complete taxonomy, resolution, naming, validation, logging, and new-dependency checklist |
| Demo credentials in UI | Removed |
| Startup validation | Added for Business Service, MCP Server, and File Processing strict profiles |
| Hardcoded secrets in docs | Replaced with placeholders |
| Log redaction | Expanded for MongoDB URIs, OpenAI, LlamaParse, eCourts, Razorpay, JWT/bearer, and generic secret key shapes |

Current P0 blockers before controlled paid/beta launch:

- Complete one live Razorpay test-mode E2E using provider test keys: order creation, signed webhook verification, idempotency/replay behavior, entitlement transition, and bad-signature negative test.
- Verify target AWS account SSM/Secrets Manager state against `ENVIRONMENT_AND_SECRETS_MAP.md`, including secret JSON shape `{"value":"..."}` and IAM read access from the deployed tasks/functions.
- Seed founding/beta access grants for existing users through the AccessGrant path before payment goes live so existing beta users do not fall back to Free by accident.

Current P1 immediately after deploy:

- Add the scheduled expiry/grace job through EventBridge so expired subscriptions are transitioned proactively instead of only at read-time through `is_usable()`.
- Add webhook failure alerting for Razorpay 4xx/5xx or run an explicit founder-monitored launch window until the alarm exists.
- Add subscription snapshot latency monitoring and alert if warm P95 exceeds 1 second.

Correctly deferred P2+ work:

- Redis-backed rate-limit migration after documented threshold triggers.
- SQS webhook decoupling after annual payment state proves real traffic shape.
- Monthly Razorpay Subscriptions after annual payments prove the state machine.
- Self-serve refunds, team seat management, and full GST invoice PDF generation.

Accepted residuals for controlled beta:

| Residual | Current Handling | Risk |
|---|---|---|
| BS to MCP invalidation has no app-level auth | Documented as internal ALB/network-boundary only | Low for controlled beta; revisit if MCP gets public or cross-task exposure |
| MCP embedding/vector config fragmentation | Fix-on-touch | Low; works today, but keep FP write-time and MCP query-time embedding settings aligned |
| Workspace SCSS budget warning | Pre-existing build warning | Cosmetic; not a launch blocker |
| Full legacy test suite has unrelated failures | Focused launch suites pass; legacy failures need separate cleanup | Accepted residual risk only if named, unrelated, and not in the launch journey |

External references:

- [MCA Companies Act, 2013](https://www.mca.gov.in/content/dam/mca/pdf/CompaniesAct2013.pdf)
- [MCA SPICe+ incorporation instruction kit](https://www.mca.gov.in/Ministry/pdf/SPICe%2B_help.pdf)
- [MCA INC-20A commencement of business instruction kit](https://www.mca.gov.in/content/dam/mca-aem-forms/instructionkits/Instruction%20Kit_INC-20A.pdf)
- [MeitY Digital Personal Data Protection Act, 2023](https://www.meity.gov.in/static/uploads/2024/02/Digital-Personal-Data-Protection-Act-2023.pdf)
- [MeitY draft Digital Personal Data Protection Rules, 2025 notice](https://www.meity.gov.in/writereaddata/files/Notice-%20Draft%20Digital%20Personal%20Data%20Protection%20Rules%2C2025.pdf)
- [MeitY IT Intermediary Rules, 2021 updated PDF](https://meity.gov.in/writereaddata/files/IT%20Intermediary%20Rules%2C%202021%20updated%20on%2028.10.2022.pdf)
- [Department of Consumer Affairs dark patterns guidelines, 2023](https://consumeraffairs.nic.in/latestnews/guidelines-prevention-and-regulation-dark-patterns-2023-0)
- [GST portal normal taxpayer registration guide](https://tutorial.gst.gov.in/userguide/registration/Apply_for_Registration_Normal_Taxpayer.htm)
- [GST portal LUT filing guide](https://tutorial.gst.gov.in/userguide/refund/Furnishing_of_Letter_of_Undertaking.htm)
- [CBIC GST advance ruling mechanism](https://cbic-gst.gov.in/pdf/e-version-gst-fliers/advnc-rulin-mechanism-gst-20Jul.pdf)
- [Income Tax Department equalisation levy overview](https://www.incometaxindia.gov.in/equalisation-levy3)
- [Startup India DPIIT benefits playbook, April 2026](https://www.startupindia.gov.in/content/dam/startupindia/Verify-Rec-Mapping/Startup-Playbook-Exclusive-Benefits-for-DPIIT-Recognised-Startups-in-India-April-2026.pdf)
- [Startup India recognition scheme](https://www.startupindia.gov.in/content/sih/en/startup-scheme.html)
- [Startup India Seed Fund Scheme guidelines](https://www.startupindia.gov.in/content/dam/invest-india/Templates/public/Guidelines%20for%20Startup%20India%20Seed%20Fund%20Scheme.pdf)
- [Startup India registered office compliance note](https://www.startupindia.gov.in/content/sih/en/reources/startup_india_notes/regulations_and_policies/compliance_for_registered_office.html)
- [Official Udyam registration portal](https://udyamregistration.gov.in/)
- [IP India trademark forms and official fees](https://ipindia.gov.in/pages/trade-marks/learn/forms-and-official-fees)
- [AWS India billing and GST setup](https://docs.aws.amazon.com/awsaccountbilling/latest/aboutv2/manage-account-payment-aispl.html)
- [AWS Activate credits](https://aws.amazon.com/startups/credits)
- [AWS Regions and Availability Zones](https://docs.aws.amazon.com/global-infrastructure/latest/regions/aws-regions.html)
- [RBI storage of payment system data circular](https://www.rbi.org.in/Scripts/NotificationUser.aspx?Id=11244&Mode=0)
- [MongoDB Atlas cloud providers and regions](https://www.mongodb.com/docs/atlas/cloud-providers-regions/)
- [Razorpay KYC documents](https://razorpay.com/docs/payments/kyc/)
- [Razorpay invoices docs](https://razorpay.com/docs/payments/invoices/?preferred-country=IN)
- [Razorpay invoice API docs](https://razorpay.com/docs/api/payments/invoices/?preferred-country=IN)
- [Google Workspace SPF setup](https://support.google.com/a/answer/33786)
- [Microsoft 365 mail flow and authentication](https://learn.microsoft.com/en-us/exchange/mail-flow-best-practices/mail-flow-best-practices)
- [OpenAI business data privacy](https://openai.com/business-data/)
- [Anthropic API data retention](https://platform.claude.com/docs/en/build-with-claude/api-and-data-retention)
- [Amazon Bedrock data use](https://repost.aws/knowledge-center/amazon-bedrock-model-data-use)

Research note: this checklist is practical founder guidance, not legal, tax, accounting, or insurance advice. Confirm incorporation filings, GST classification, SAC/HSN, TDS, reverse charge, DPDP timelines, IT Act applicability, consumer law posture, and SaaS contract terms with a CA, CS, and Indian technology lawyer before collecting money or signing larger customers.

## India-First Readiness Judgement

The India-first default is correct for beta. Do not import US SaaS assumptions into an Indian legal-tech launch.

- AWS `ap-south-1` should remain the default production region because OmInsights is serving Indian lawyers first and the current topology already expects Mumbai.
- AWS Activate credits are worth pursuing, but only after the website, company email, AWS paid-tier account, and product story are credible. Credits are in USD and should not be allowed to hide unit-cost mistakes.
- Bedrock is attractive for trust and AWS-credit alignment, but direct OpenAI/Anthropic APIs remain acceptable if quality/cost is better and commercial data terms are used. The hard rule is no consumer AI accounts for lawyer data.
- MongoDB Atlas should be in AWS Mumbai or the closest India-aligned region available for the selected tier. The region choice affects latency, cost, tier availability, and search-node options.
- CloudFront, GitHub, email, payment gateways, AI providers, DNS, and some observability tools are not purely Mumbai-local. Document this honestly on the trust page if customers ask.
- Indian lawyer trust will come from source links, deletion/export, no-training stance, clear support, uptime during hearing prep, and usable invoices. They will not care whether the internals are Lambda, ECS, MongoDB, or Bedrock.
- Use AWS India billing and GST details where possible so cloud spend becomes clean company expense and tax-credit evidence. Do not run beta cloud spend forever on a personal card.
- For global expansion, start with legal/tax/payment design and static frontend/edge routing. Do not build multi-region data architecture before India beta proves repeat usage.

## P0 Before Real Beta

P0 is required before inviting real lawyers to use OmInsights with live matter data.

### Company And Statutory Setup

Real matter beta should not look like a personal side project. If OmInsights is not incorporated yet, keep real-data pilots extremely controlled, non-paid, and contract-light until the entity path is locked.

- [ ] Decide the entity path before real beta. India-first default: Indian Private Limited company. Delay US parent or Stripe Atlas unless there is a clear fundraising/customer reason.
- [ ] Confirm proposed company name, brand name, and domain can coexist: example `OmInsights Technologies Private Limited` can operate under `OmInsights`, but trademark and public documents should match intentionally.
- [ ] Run MCA name availability and trademark search before spending public beta reputation on the brand.
- [ ] Prepare DSCs for proposed directors/subscribers and confirm DIN/PAN/Aadhaar/KYC readiness.
- [ ] Confirm Pvt Ltd basics: minimum two directors, minimum two shareholders, at least one resident director, registered office proof, NOC from owner if using rented/coworking/family premises, and clean subscriber documents.
- [ ] File incorporation through MCA SPICe+ with e-MOA/e-AOA and linked registrations handled by the CA/CS.
- [ ] Verify company PAN and TAN after incorporation; do not assume every downstream provider reads MCA output correctly.
- [ ] Open a company current account in the exact legal name before live payment collection.
- [ ] Pass board resolution for bank account, payment gateway, cloud accounts, founder authority, and initial operational spend.
- [ ] File INC-20A declaration of commencement of business within 180 days of incorporation before the company starts business operations.
- [ ] Hold the first board meeting and appoint the first statutory auditor within the Companies Act timeline.
- [ ] Execute founder IP assignment into the company after incorporation: code, docs, designs, prompts, workflows, domains, brand assets, and prior OmInsights work.
- [ ] Execute founder/shareholder agreement or solo-founder board records covering IP, confidentiality, founder role, future vesting expectations, expense approvals, and what happens if a co-founder joins later.
- [ ] Set a related-party transaction policy from day one: founder salary, reimbursements, founder-owned laptop/assets, home office usage, loans, family payments, and founder/vendor contracts need CA/CS review, board approval where required, and clean disclosure.
- [ ] File the OmInsights word mark before broad beta if the name is clean. Start with Class 42 for SaaS/software services; add Class 9 or logo classes only if counsel says the use case justifies the extra cost.
- [ ] Register Udyam/MSME after incorporation if eligible; it is low effort and useful for banking, credibility, and delayed-payment protections.
- [ ] Apply for DPIIT Startup Recognition after incorporation, website, company email, and a clear innovation/product note are ready.
- [ ] Confirm state-specific Shops and Establishments applicability for the registered office or actual work location. If OmInsights is fully virtual with no walk-ins/employees at the registered office, applicability may differ by state and facts.
- [ ] Create a compliance calendar owned by the founder and CA/CS from day one: ROC filings, board meetings, auditor appointment, DSC renewal, DIR-3 KYC, ITR, GST returns if registered, TDS, professional tax, and annual accounts.

### Company Trust Surface

- [ ] Own and use a credible OmInsights domain, preferably `ominsights.in` for India-first trust and `.com` if available for future global expansion.
- [ ] Create company-domain email for founder, support, security/privacy contact, and transactional product messages.
- [ ] Configure SPF, DKIM, and DMARC for the company email domain before sending beta invites, payment receipts, support replies, or legal/data notices.
- [ ] Confirm email workspace country, timezone, and data-center posture match the India-first company posture. If the workspace was accidentally created in a US/non-India data center, request migration or recreate it before real-data or paid beta.
- [ ] Perform provider tenant/control-plane region sanity checks for every core vendor, not just runtime data stores: Zoho, AWS, MongoDB Atlas, Razorpay, GitHub, AI providers, analytics, and support tools. Record any mismatch between display country, billing country, tenant data center, runtime region, and invoice/tax country before real-data beta.
- [ ] Publish a basic website that says what OmInsights does for Indian litigation readiness, who it serves, and how to contact the company.
- [ ] Publish mandatory trust pages: Contact, Privacy, Terms, Refund/Cancellation if payments are planned, Pricing or beta pricing note, and Support/Grievance contact.
- [ ] Publish beta terms that explain beta status, data handling, deletion, support expectations, no-lawyer-replacement positioning, AI verification responsibility, and liability limits.
- [ ] Publish a privacy/trust page before real matter uploads, including no model training on beta matter data by default and a clear retention/deletion posture.
- [ ] Create a support channel that is more serious than ad hoc founder WhatsApp: support email plus founder escalation for pilot users.
- [ ] Prepare a beta user register with business name, lawyer name, contact, domain, active pilot scope, access grant, and deletion/export status.
- [ ] Prepare a simple beta agreement or acceptance email for each pilot: pilot period, scope, allowed data, support path, confidentiality, deletion/export, and conversion discussion date.

### Legal And Data Stance

- [ ] State that user-uploaded documents, generated outputs, and reviewed matter data belong to the customer or their business.
- [ ] State that beta matter content is not used for model training or fine-tuning.
- [ ] Confirm AI providers through commercial/API terms only. Do not process lawyer matter data through consumer ChatGPT, consumer Claude, personal Gmail attachments, or personal file-sharing workflows.
- [ ] Publish a DPDP-style consent notice: what data is collected, why it is collected, how it is used, who processes it, how long it is retained, and how the user can request correction or deletion.
- [ ] Appoint and publish a grievance/privacy contact for beta. Founder can own it initially, but the name, email, and response workflow must be real.
- [ ] Define Data Principal request handling for access, correction, erasure, grievance, and nomination/authorized representative handling where applicable.
- [ ] Prepare breach response workflow: classify breach, stop exposure, preserve evidence, notify impacted beta customers, and have counsel confirm regulator notification obligations under current DPDP rules.
- [ ] Keep a data inventory for beta: account data, lawyer/chamber metadata, matter metadata, uploaded PDFs, parsed text, chunks, embeddings, source snapshots, AI outputs, logs, support exports, billing records, and backups.
- [ ] Confirm raw provider snapshots use the documented TTL path and do not become permanent hidden legal archives.
- [ ] Confirm normalized matter data remains source-linked even after raw snapshot expiry.
- [ ] Define delete-on-request behavior for beta businesses, matters, uploaded documents, readiness packets, timeline, obligations, change signals, CE session memory, and provider snapshots.
- [ ] Define export-on-request behavior for beta businesses: matters, uploaded file list, packet PDFs/Markdown, reviewed obligations, timelines, source references, billing records, and a machine-readable export where feasible.
- [ ] Define what cannot be immediately deleted because of legal, security, tax, payment, backup, or fraud-prevention retention duties.
- [ ] Ensure no raw privileged document text, provider tokens, prompts, or secret-like values appear in normal logs, UI errors, telemetry, or support exports.
- [ ] Keep eCourtsIndia `Order + AI` / provider order text out of default import, refresh, readiness, and demo flows; use lawyer-uploaded PDFs and OmInsights-owned chunks for analysis.
- [ ] Confirm provider terms for storing, displaying, caching, transforming, and commercially using court data and legal authority data before public beta.
- [ ] Publish and show `not legal advice` positioning in ToS, onboarding, AI outputs, and readiness packets: OmInsights is a productivity and readiness tool, not a law firm, not a substitute for qualified legal counsel, and not an attorney-client relationship.
- [ ] Add visible AI verification language to generated obligations, summaries, packet sections, and source-linked reasoning: lawyer must verify before filing, arguing, sending, or relying.
- [ ] Cap contractual liability in beta terms after lawyer review. Do not promise guaranteed legal outcomes, guaranteed accuracy, or guaranteed hearing success.
- [ ] Add user indemnity for misuse, unlawful uploads, third-party data without authority, and reliance on AI output without professional verification.
- [ ] Review IT Act intermediary posture with counsel if OmInsights stores user-uploaded content and generated content. Minimum practical posture: ToS prohibits unlawful content, grievance process exists, records retention is mapped, and government/court takedown workflow is not improvised during an incident.
- [ ] Review Consumer Protection and dark-pattern risk before payment flows: no hidden charges, no confusing cancellation, no forced continuity, no fake urgency, no disguised ads, no hard-to-find refund policy.
- [ ] Evaluate professional indemnity and cyber liability insurance before paid beta; do not buy a policy blindly, but know the quote, exclusions, and whether AI/productivity-tool claims are covered.

### AWS And Infrastructure

- [ ] Confirm `ap-south-1` is the production home region for AWS resources unless a specific service forces a documented exception.
- [ ] Confirm MongoDB Atlas production cluster region and network path are aligned with India-first latency and data posture.
- [ ] Create or migrate the production AWS payer setup to company-owned email and billing details, not a personal Gmail/personal card setup.
- [ ] If the entity is Indian, configure AWS India billing, company PAN, GSTIN when available, tax address, billing contacts, and invoice download workflow so cloud costs become clean company expenses.
- [ ] Configure AWS account root MFA, IAM Identity Center or least-privilege deploy identities, and no long-lived human admin credentials in scripts.
- [ ] Separate production, staging, and development accounts or at least separate environments with clear names, budgets, secrets, and deployment roles.
- [ ] Configure AWS Budgets and alerts for total monthly spend, AI/model usage, CloudWatch logs, data transfer, S3, Lambda, ECS/Fargate, and provider/API cost categories where available.
- [ ] Set CloudWatch log retention explicitly; do not leave beta logs retained indefinitely.
- [ ] Verify Secrets Manager and SSM values are wired from the same cold-start loading path production uses.
- [ ] Verify S3 buckets for document uploads have encryption, public access blocked, lifecycle policy, and scoped IAM.
- [ ] Verify CloudFront and API Gateway domains, certificates, CORS, and health endpoints are production-shaped.
- [ ] Verify Business Service Lambda timeout, API Gateway timeout, CE/MCP task timeout, and file-processing queue deadlines line up with user-facing latency budgets.
- [ ] Verify SQS queues, dead-letter queues, retry policy, and idempotency behavior for file processing.
- [ ] Verify MongoDB Atlas indexes exist in the target beta database before traffic; do not rely on request-time index creation.
- [ ] Perform one backup/restore or snapshot recovery drill for MongoDB Atlas before real beta.
- [ ] Confirm Atlas backups, project ownership, billing owner, organization owner, API keys, network access lists, and database user roles are company-controlled.
- [ ] Keep MongoDB Atlas and S3 in or near Mumbai for India beta unless there is a measured cost or service-availability reason to do otherwise.
- [ ] Document every service that is global or not strictly `ap-south-1`: CloudFront, domain/DNS, GitHub Actions, email provider, payment gateway, LLM provider, observability vendor, and support tooling.
- [ ] Confirm park/unpark or cost-saving scripts cannot accidentally delete beta data.

### Code And Product Gates

- [ ] Legal route boundary stays under `/v1/businesses/me/verticals/legal`.
- [ ] Every Legal vertical route uses backend-derived `business_id`, user identity, and domain guard.
- [ ] No OmInsights UI code calls Context Engine, MCP Server, File Processing, MongoDB, Redis, S3, or AWS APIs directly.
- [ ] Legal matter CRUD, CNR preview, confirm import, source snapshot, timeline, obligations, change signals, document linking, check updates, post-hearing capture, and readiness packet flows work for an authenticated legal business.
- [ ] Readiness packet can show useful deterministic matter facts without CE/MCP or LLM dependency.
- [ ] Missing, stale, conflicting, or unsupported data is visible as uncertainty, not hidden.
- [ ] AI/provider-created obligations are unreviewed until lawyer action.
- [ ] Linked document retrieval for matter-specific workflows is scoped to the authenticated business and matter-linked documents.
- [ ] Cross-business matter, document, packet, source snapshot, payment, invoice, and session access tests pass or have explicit blocker status.
- [ ] UI production build passes.
- [ ] Business Service scoped tests pass for Legal, Business Mode, payment, document service, and entitlement guards.
- [ ] Context Engine and MCP health paths are verified for normal Ask AI, but CE-heavy Legal readiness remains behind the later Phase 3 gate.
- [ ] UI copy does not promise broad legal OS, generic legal research replacement, or verified legal advice.

### Operations

- [ ] Create a pilot data cleanup process and verify it once on a non-production test business.
- [ ] Define incident owner and escalation path for beta users.
- [ ] Build a founder contact sheet: CA, CS, lawyer, bank RM, Razorpay support/escalation, AWS support path, MongoDB support path, insurance broker, and emergency engineering owner.
- [ ] Prepare a founder-led onboarding script for 3-5 lawyers.
- [ ] Prepare a matter import trust test: each lawyer imports 10 real matters or safe CNRs.
- [ ] Prepare a hearing readiness test: compare manual prep versus OmInsights for at least 10 upcoming hearings.
- [ ] Prepare beta capture fields: active matters, documents uploaded, readiness packets generated, time saved, missed action caught, trust objection, willingness to pay, and peer recommendation.
- [ ] Prepare manual support workflow for failed import, provider outage, stuck document processing, wrong readiness output, billing issue, and data deletion request.
- [ ] Prepare manual legal/data request workflow: export, delete, account lock, breach concern, incorrect matter import, wrong AI output, and provider data dispute.
- [ ] Create a private beta changelog and incident log, even if it starts as a simple Notion/Google Doc.

## P1 Before Paid Beta

P1 is required before collecting money from India beta customers.

### Payment And Invoicing

- [ ] Do not collect paid beta revenue into a personal account. Paid beta should use company current account, company payment gateway, and company invoice/receipt path.
- [ ] Complete GST registration before paid India B2B beta unless CA gives a written reason not to. For practical SaaS founder purposes, do not rely on informal threshold advice.
- [ ] Confirm the correct GST treatment with CA: SaaS/OIDAR/software service classification, SAC code, intra-state CGST/SGST versus inter-state IGST, B2B place-of-supply, export-of-services readiness, and whether any reverse-charge or import-of-service treatment applies to vendors.
- [ ] If GST classification remains genuinely ambiguous after CA review, consider a GST Advance Ruling before meaningful paid scale. It is not needed for every startup, but it is worth considering if OmInsights could be argued as OIDAR, IT services, legal-tech service, or mixed supply.
- [ ] Confirm GST-compliant invoice template fields: legal name, GSTIN, billing address/state, customer legal name/GSTIN where available, place of supply, SAC/description, taxable value, tax breakup, total, invoice number, invoice date, payment reference, and terms.
- [ ] If any non-India customer is likely in the first year, prepare annual LUT filing under GST so export invoices can be treated as zero-rated exports without paying IGST upfront, subject to CA confirmation.
- [ ] Publish Razorpay-required website pages before live activation: Contact with physical/business address, Terms, Privacy, Refund/Cancellation, Pricing or plan page, and support email.
- [ ] Complete Razorpay KYC with company PAN, incorporation certificate, GSTIN if applicable, bank account proof, director/authorized signatory KYC, website, and business category that reflects SaaS/software/productivity rather than legal practice.
- [ ] Complete one real Razorpay test-mode E2E with provider test keys: create checkout/order, complete payment, receive signed webhook, activate subscription, create payment/invoice record, and show updated plan in UI.
- [ ] Keep paid activation webhook/provider-truth only; frontend redirect must not activate access.
- [ ] Verify webhook signature validation, provider event idempotency, duplicate delivery handling, amount mismatch rejection, currency mismatch rejection, failed first charge behavior, and unknown provider order behavior.
- [ ] Capture GSTIN, legal name, billing email, billing address/state, plan, amount, tax amount when applicable, provider payment ID, and invoice/receipt reference.
- [ ] Confirm whether Razorpay dashboard invoices are sufficient for pilot buyers. Razorpay invoice APIs have limitations for GST-compliant automation, so OmInsights may need its own GST invoice PDF path even if Razorpay handles payment collection.
- [ ] Seed founding, beta, coupon, trial, or support grants through the AccessGrant path rather than hacking Free or manually editing plans.
- [ ] Confirm best-valid-access-wins across Free, paid subscription, founding grant, and beta grant.
- [ ] Prepare manual refund/support process with stored refund metadata even if self-serve refunds are not built.
- [ ] Confirm payment metadata is minimized and stored in India-first systems where practical. Razorpay owns regulated payment data; OmInsights should not store card data or unnecessary raw payment payloads.
- [ ] Set up CA-owned workflow for GSTR-1/GSTR-3B, payment reconciliation, credit notes/refunds, invoice numbering, TDS if applicable, and advance tax reminders.

### Statutory Compliance Calendar

- [ ] First board meeting held and minuted.
- [ ] Auditor appointment completed and tracked.
- [ ] INC-20A filed within 180 days of incorporation.
- [ ] Statutory registers created: members, directors/KMP, charges if any, share certificates, minutes, and contracts/arrangements where applicable.
- [ ] ROC annual filing reminders created: AGM, AOC-4, MGT-7/MGT-7A, Director's Report, signed financial statements, auditor report, DIR-3 KYC, and any event-based filings.
- [ ] Director's Report and financial statement signing are tracked even for a zero-revenue or short first financial year.
- [ ] Related-party transactions are approved and disclosed where required: founder salary, reimbursements, loans, founder assets, home office use, family/vendor payments, and contracts with founder-controlled entities.
- [ ] DSC expiry dates for directors and professionals are tracked so MCA/GST filings are not blocked during filing season.
- [ ] Income tax, advance tax, TDS, GST, professional tax, Shops and Establishments, EPF/ESI threshold, and contractor compliance reviewed with CA.
- [ ] Founder reimbursements, cloud subscriptions, SaaS vendors, AI vendors, domain purchases, and contractor payments are paid from or reimbursed into company books with invoices.
- [ ] Foreign vendor payments are made as company business payments from the current account or company payment method where possible, not through the founder's personal LRS path.
- [ ] Foreign vendor payments are reviewed with CA for TDS under Section 195, DTAA documentation, equalisation levy history/current applicability, GST reverse charge/import-of-services treatment, and invoice evidence.
- [ ] If serving customers outside India later, export-of-services GST treatment and foreign inward remittance documentation are designed before the first foreign paid customer.

### Paid Limits And Cost Controls

- [ ] Paid plan limits are visible in Plan & Usage and enforced by Business Service.
- [ ] Backend can deny query, upload/storage, legal matter create/import, readiness packet generation, AI export, custom-tool publish, and KB creation with clear action, current usage, limit, and recommended plan.
- [ ] Internal cost events exist or are ready for query, upload, legal matter import, readiness packet generation, packet export, provider calls, token usage, storage growth, and document processing.
- [ ] Provider cost tracking exists for eCourtsIndia and Indian Kanoon before any provider-heavy paid beta.
- [ ] AI token cost tracking exists before CE-heavy readiness, matter-scoped Ask AI, or broad document chat is sold as paid value.
- [ ] No plan offers unlimited AI, unlimited refresh, unlimited document processing, unlimited storage, or unlimited provider calls.
- [ ] Free beta has a conversion path and expiry/review date; do not run indefinite free beta.

### Paid Beta Product Promise

- [ ] Paid beta positioning is source-linked matter readiness, not generic AI legal assistant.
- [ ] Pricing tests are explicit: solo, small chamber, and founding/beta access.
- [ ] Own-document access remains available even after downgrade, cancellation, failed renewal, or expired grant.
- [ ] Over-limit matters become inactive/read-only through documented non-destructive behavior, never deleted by plan change.
- [ ] Support response expectation is documented for paid beta customers.

## P2 Before Scaling Beta

P2 is required before expanding beyond a small founder-led beta.

### Monitoring And Reliability

- [ ] Create dashboards for API error rate, API latency, CE failures, MCP failures, file-processing queue age, dead-letter queue count, S3 upload failures, MongoDB Atlas latency, provider latency, readiness packet latency, token cost, and provider/API cost.
- [ ] Alert on payment webhook failures, duplicate webhook spikes, checkout creation failure, amount mismatch, and subscription activation repair events.
- [ ] Alert on document-processing failures, parse/chunk/embed failures, stuck documents, and DLQ growth.
- [ ] Alert on CE/MCP unavailable states, LLM auth failures, model timeout, and high token spend.
- [ ] Track P95 subscription snapshot, legal matter list, import preview, check updates, readiness packet, upload, and Ask AI latency.
- [ ] Add snapshot cache or entitlement read model only if beta P95 proves the need.

### Beta Analytics

- [ ] Track the beta validation gates: 5 lawyers import 10 matters each, 10 hearing packet tests, 3 lawyers return 3+ times per week, and 2 lawyers give explicit or conditional willingness-to-pay.
- [ ] Track time from first login to populated matter and first source-grounded value.
- [ ] Track imported field acceptance, obligation acceptance/edit/dismissal, source drawer opens, proof links, and readiness packet reuse.
- [ ] Track cost per active matter, cost per active paid business, cost per packet, cost per AI action, and provider cost per active lawyer.
- [ ] Track trust objections as structured product evidence, not only support notes.

### Team Access And Security

- [ ] Add or verify explicit business memberships and owner/member roles.
- [ ] Add seat assignment model before multiple lawyers use one chamber workspace heavily.
- [ ] Add one-active-AI-generation-per-seat enforcement before CE-heavy paid usage.
- [ ] Add matter access policy collection before restricted chamber matters or external counsel/client access.
- [ ] Add audit logs for document access, source snapshot access, packet generation, AI-generated actions, payment changes, and deletion/export requests.
- [ ] Run cross-business and cross-membership isolation tests with duplicate matter names, duplicate document names, and similar CNRs.

### Provider And Expansion Readiness

- [ ] Review provider terms for storage, display, caching, transformation, attribution, rate limits, support SLA, commercial beta use, and failure billing.
- [ ] Keep eCourtsIndia and Indian Kanoon separated behind provider-neutral contracts.
- [ ] Keep India-first infrastructure as the default; future global expansion should start with static frontend/edge and routing strategy before multi-region data complexity.
- [ ] Keep GitHub organization, AWS account, MongoDB Atlas organization, Razorpay account, domain registrar, email workspace, and observability tools owned by company emails with founder recovery access and MFA.
- [ ] Apply for GitHub for Startups/GitHub Enterprise credits only when the org, domain, company email, security settings, and repo hygiene are credible. GitHub Team or Free is enough for early beta if branch protection and secrets scanning discipline are in place.
- [ ] Keep Google Workspace versus Microsoft 365 as a founder-operating decision, not a lawyer-facing product decision. What matters for customers is branded email, deliverability, support accountability, and signed business documents.
- [ ] Revisit AWS Activate Portfolio, GitHub for Startups, Cloudflare/Vercel/Sentry credits, Datadog, HubSpot, Intercom, or other partner perks only after usage, website, company email, and pilot story are credible.

## Founder Mistakes To Avoid

- Inviting lawyers with real privileged documents while the company is still operating through personal email, personal AWS billing, personal payment accounts, and no beta terms.
- Incorporating and then missing INC-20A, auditor appointment, board minutes, GST returns, TDS, DIR-3 KYC, or annual ROC filings because "we are still pre-revenue."
- Applying for cloud/startup credits before domain, website, company email, and pilot story are credible.
- Letting startup credits dictate architecture or hide broken unit economics.
- Starting 90-day or 12-month credit clocks before OmInsights has enough usage to consume the credits.
- Taking free beta users without a conversion date, paid option, or written commitment path.
- Offering unlimited AI, unlimited court refresh, unlimited storage, or unlimited document processing.
- Choosing US incorporation, Stripe Atlas, Mercury, Brex, or Ramp before India payment/GST readiness is clear.
- Creating a US entity first and later discovering Indian lawyers want INR invoices, GSTIN, local support, and an Indian contracting party.
- Paying AWS/OpenAI/Anthropic/MongoDB/GitHub from a founder personal card for months and later trying to clean it up as company spend without clean invoices, board approval, or reimbursement records.
- Treating a zero-revenue first year as no-compliance year. ROC filings, financial statements, director report, auditor report, and board records still matter.
- Using consumer AI tools or personal accounts for lawyer matter data because commercial API setup feels slower.
- Assuming `not legal advice` in one Terms page is enough; the product UI and generated outputs must carry verification posture too.
- Forgetting founder IP assignment. Investors and enterprise customers will ask whether the company actually owns the product.
- Filing the wrong trademark class, filing only the logo when the word mark matters more, or waiting until public launch to check brand conflicts.
- Activating Razorpay without separate Refund/Cancellation, Contact, Terms, Privacy, and Pricing pages.
- Relying on Razorpay/API receipts as GST invoices without checking the GST-compliant invoice path.
- Ignoring foreign vendor tax treatment for AWS, OpenAI, Anthropic, MongoDB, GitHub, Vercel, Datadog, or other SaaS invoices.
- Letting logs, support exports, analytics, or traces become a shadow database of privileged legal text.
- Keeping raw provider payloads or privileged legal data forever because storage feels cheap.
- Pitching generic AI instead of source-linked matter readiness.
- Building enterprise RBAC, multi-region deployments, Kubernetes, or Datadog-scale observability before trust proof.
- Running beta without cost per active matter, packet, provider call, upload, and AI action.
- Treating a successful request as proof that the intended capability ran; always verify the sink, source map, packet, tool execution, queue write, or billing mutation.
- Hiding uncertainty to make the product look smarter. For Legal, visible `cannot determine` is a trust feature.

## Go / No-Go Gates

| Gate | Allowed | Required Before Entry | Not Allowed |
| --- | --- | --- | --- |
| Demo Beta | Controlled demos with seeded or safe sample data and founder supervision | Legal demo path, no secret leaks, basic UI/BS verification, clear demo caveats | Real privileged documents, paid promises, broad invites |
| Real Data Beta | 3-5 lawyers using real active matters in a controlled pilot | All P0 items, entity path locked, beta terms, deletion path, privacy/trust stance, infra budgets, isolation checks, support process | Public launch, paid collection, unlimited usage, personal-account operations |
| Paid Beta | Founder-led paid pilots or written purchase commitments | All P1 items, company current account, Razorpay test-mode E2E, GST/invoice path, paid limits, cost tracking, CA-owned compliance calendar | Live money through unverified webhook path, indefinite free beta, personal-account revenue |
| Scaling Beta | Expanded invite list beyond founder-led pilots | P2 monitoring, beta analytics, cost sanity, provider terms review, stronger access model where needed | Enterprise promises, multi-region complexity, unsupported high-volume usage |

## Founder Execution Checklists

These are the practical work buckets. The point is to avoid wasting founder energy where a CA/CS/lawyer/provider must do the job anyway.

### Can Do From Browser Or Home

- [ ] Buy or confirm the OmInsights domain and lock registrar MFA.
- [ ] Set DNS owner account recovery, domain auto-renewal, and access sharing.
- [ ] Create company email workspace after domain control: founder, support, privacy/grievance, security, billing, and no-reply/transactional sender.
- [ ] Verify email workspace country, timezone, and data-center posture; for India-first beta, do not leave the long-term identity provider in a US/non-India data center or New York timezone by accident.
- [ ] Configure SPF, DKIM, DMARC, MX, and recovery email routing.
- [ ] Publish basic website: product description, India Legal beta positioning, founder/company contact, pricing/beta pricing, terms, privacy, refund/cancellation, and support/grievance contact.
- [ ] Create GitHub organization with company email, private repos, branch protection, required review for protected branches, secret scanning, Dependabot or equivalent dependency alerts, and MFA.
- [ ] Create AWS account or AWS Organization with company email, root MFA, alternate contacts, budgets, billing alerts, India billing/tax setup, and IAM Identity Center.
- [ ] Create MongoDB Atlas organization/project with company email, MFA, billing owner, backup policy, Mumbai/AWS region choice, least-privilege DB users, and network access rules.
- [ ] Create Razorpay account in test mode, collect KYC requirements, and verify website/page readiness before live activation.
- [ ] Create official Startup India login and prepare DPIIT recognition materials after incorporation: pitch note, website, email, incorporation proof, product description, and innovation/scalability statement.
- [ ] Register Udyam/MSME online after incorporation if CA confirms eligibility and classification.
- [ ] Search IP India trademark database for OmInsights word mark conflicts before filing.
- [ ] Apply for AWS Activate Founders only after the website, company email, AWS paid-tier account, and pilot story are credible.
- [ ] Apply for MongoDB for Startups only after Atlas organization, company email, website, and usage story are credible.
- [ ] Prepare but delay Cloudflare, Vercel, Sentry, Azure, GitHub Enterprise, and similar startup credits unless there is a concrete architecture need, partner route, and billing guardrail.
- [ ] Create Notion/Linear/Slack/PostHog/Sentry only where there is immediate operational use; keep nice-to-have perks parked.
- [ ] Prepare beta user register, incident log, support inbox labels, deletion/export tracker, and pilot conversion date tracker.
- [ ] Prepare no-training/no-legal-advice/AI-verification snippets for UI, onboarding, email, ToS, and readiness packets.
- [ ] Prepare AWS budget alarms, CloudWatch retention, S3 lifecycle, Atlas backup settings, and cost tags before live beta traffic.
- [ ] Prepare manual invoice format draft and reconcile it with Razorpay/GST requirements before paid beta.

### Needs External Dependency

- [ ] CA/CS: incorporate Indian Pvt Ltd through SPICe+, e-MOA/e-AOA, PAN/TAN verification, registered office documentation, and post-incorporation compliance setup.
- [ ] CA/CS: file INC-20A, maintain board minutes, appoint auditor, create statutory registers, handle related-party approval/disclosure, prepare Director's Report/financial statements calendar, and set up ROC compliance calendar.
- [ ] CA: GST registration, GST return workflow, SAC classification, invoice schema, place-of-supply logic, input credit workflow, LUT/export-of-services readiness, GST advance ruling decision, and refund/credit-note treatment.
- [ ] CA: TDS, advance tax, reverse charge, foreign SaaS/AI vendor payments, AWS/Mongo/OpenAI/Anthropic invoices, DTAA documentation, and accounting entries.
- [ ] Lawyer: beta terms, privacy notice, DPDP consent/data-rights posture, DPA/template customer agreement, no-legal-advice disclaimer, limitation of liability, indemnity, confidentiality, and incident notice language.
- [ ] Lawyer: IT Act/intermediary applicability, Consumer Protection/dark-pattern review, provider data terms, court data licensing/use posture, and legal-tech professional-liability wording.
- [ ] Trademark agent/IP lawyer: trademark search and filing strategy for word mark, logo, classes, objections, and future US/global filing path.
- [ ] Bank RM: current account, board resolution format, authorized signatory, debit card/netbanking limits, UPI, foreign payment/card enablement, and statement export.
- [ ] Razorpay onboarding/support: live KYC, business category, website review, settlement account, webhook domain, payment method activation, invoices, refunds, and support escalation.
- [ ] Insurance broker: professional indemnity, cyber liability, errors and omissions, exclusions for AI outputs/legal-tech, deductible, claim process, and minimum sensible cover.
- [ ] AWS/MongoDB support or partner: Activate/provider credits, Atlas startup credits, support plan decision, production account structure, billing ownership, and region/service exceptions.
- [ ] Security reviewer or senior engineer friend: tenant isolation, secret handling, log redaction, S3 policy, Atlas access, webhook verification, and beta data deletion drill.

### People To Line Up Before Real Beta

- [ ] One CA who has handled Indian SaaS/GST/vendor invoices, not only individual tax returns.
- [ ] One CS or CA firm comfortable with MCA V3, SPICe+, INC-20A, and ROC compliance.
- [ ] One Indian technology/startup lawyer comfortable with SaaS contracts, DPDP, AI disclaimers, and legal-tech risk.
- [ ] One trademark/IP contact for brand clearance and filing.
- [ ] One bank relationship manager who can move current account/KYC issues quickly.
- [ ] One Razorpay onboarding/contact path before live activation pressure starts.
- [ ] One AWS/cloud person who can sanity-check budgets, IAM, logs, S3, and deployment ownership.
- [ ] Three to five trusted lawyer beta users who will give matter-readiness feedback, not just encouragement.

### Startup Program Timing

- [ ] Apply now: domain, company email, GitHub org, AWS account, MongoDB Atlas org, Razorpay test mode, Udyam after incorporation, DPIIT after incorporation/website/email, AWS Activate Founders once profile is credible.
- [ ] Apply later: AWS Activate Portfolio, GitHub for Startups, Startup India Seed Fund Scheme through an approved incubator, Cloudflare/Vercel/Sentry/Azure credits, Datadog, HubSpot, Intercom, Mixpanel, Slack/Notion paid credits, accelerator/VC-linked perks, and any program whose credits expire quickly.
- [ ] Delay or skip for now: Stripe Atlas, Mercury, Brex, Ramp, US entity banking, Datadog-scale observability, enterprise GitHub, enterprise RBAC tooling, and multi-region infrastructure unless a concrete customer or investor need appears.
- [ ] Treat email data-center correction as P0 cleanup, not as a nice-to-have branding detail.

## Minimum Verification Commands

Run these after code changes that affect the beta gate. For this document-only checklist, `git diff --check` is enough.

Business Service scoped checks:

```bash
cd /Users/yaswanthmuppala/Om_Projects/om-insights-business-service
python3 -m pytest tests/business_mode tests/verticals/legal tests/test_document_service.py -q
python3 -m py_compile api/verticals/legal/*.py api/v1/business_mode/*.py
```

OmInsights UI production build:

```bash
cd /Users/yaswanthmuppala/Om_Projects/om-insights-ui
npm run build -- --configuration=production
```

Infra and runtime smoke checks:

```bash
cd /Users/yaswanthmuppala/Om_Projects/om-insights-infra
# Run the environment-specific smoke script or release runbook for:
# AWS region/config, Secrets/SSM, S3 upload path, SQS/File Processing flow,
# API Gateway public path, Business Service health, CE/MCP health, and MongoDB Atlas index readiness.
```

Browser beta path:

```text
Register -> create/select Legal workspace -> import CNR -> inspect source ->
confirm matter -> link document -> check updates -> review obligations ->
prepare readiness packet -> open Plan & Usage -> run payment test flow.
```

## Final Beta Posture

OmInsights should not go to beta as:

```text
AI for legal documents.
```

It should go to beta as:

```text
A source-linked matter readiness workspace for Indian litigation.
```

The company setup, infra, code, payment path, and founder operations should all serve that one goal: real lawyers trust OmInsights with real active matters, return before hearings, and pay for readiness because it saves time or catches risk.

## Final Founder One-By-One Checklist

Use this as the founder's final beta runway checklist.

### First 48 Hours

- [ ] Pick the India-first entity path and stop overthinking US incorporation unless fundraising/customer evidence demands it.
- [ ] Line up a CA/CS who has handled Indian SaaS/GST/company compliance.
- [ ] Line up an Indian technology/startup lawyer who understands SaaS, DPDP, AI disclaimers, and legal-tech risk.
- [ ] Confirm the OmInsights domain, registrar access, MFA, renewal, and DNS owner.
- [ ] Create company email or decide the exact workspace provider; configure SPF, DKIM, and DMARC.
- [ ] Create a founder operating folder for incorporation, bank, GST, Razorpay, policies, invoices, and compliance calendar.

### Before Any Real Lawyer Data

- [ ] Website is live with clear India Legal beta positioning and real contact details.
- [ ] Privacy/trust page says no model training on beta matter data by default.
- [ ] Beta terms, no-legal-advice disclaimer, AI verification language, support/grievance email, and deletion/export posture are published or ready for pilot agreement.
- [ ] Real beta users are recorded in a beta register with scope, pilot period, support path, and conversion discussion date.
- [ ] AWS, MongoDB Atlas, GitHub, domain registrar, and email workspace are company-controlled or migration plan is documented.
- [ ] AWS budget alarms, log retention, S3 public-access block, Secrets/SSM wiring, Atlas backups, and Atlas indexes are verified.
- [ ] Tenant isolation, Legal CRUD/import/update/readiness packet path, document linking, and production UI build are verified.
- [ ] No raw privileged text, provider tokens, prompts, secrets, or payment credentials appear in normal logs or support exports.
- [ ] Export-on-request and delete-on-request are defined for matters, documents, packets, source references, AI outputs, billing records, logs, and backups.

### Before Paid Beta

- [ ] Indian Pvt Ltd incorporation is complete or the paid-beta contracting entity is otherwise explicitly approved by CA/lawyer.
- [ ] INC-20A, first board meeting, auditor appointment, statutory registers, DSC expiry tracker, and ROC calendar are owned by CA/CS.
- [ ] Founder IP assignment to the company is signed for code, docs, prompts, designs, domains, and brand assets.
- [ ] Related-party transactions are reviewed: founder salary, reimbursements, personal-card cloud spend, founder assets, family/vendor payments, and home office use.
- [ ] Current account is open in the exact company legal name.
- [ ] GST registration, SAC classification, invoice template, place-of-supply logic, GST return workflow, and Razorpay live KYC documents are ready.
- [ ] GST Advance Ruling decision is made if classification remains ambiguous after CA review.
- [ ] LUT/export-of-services path is prepared if non-India customers may arrive in the first year.
- [ ] Foreign vendor payment workflow is clean: company payment method, invoices in company name where possible, TDS/DTAA/reverse-charge/equalisation-levy review with CA.
- [ ] Razorpay test-mode E2E is complete with signed webhook activation, idempotency, amount/currency checks, invoice/receipt record, and UI plan update.
- [ ] Paid access is activated only from provider webhook truth, never from frontend redirect or manual DB edits.
- [ ] Paid limits are visible in UI and enforced in Business Service for AI, uploads, storage, matters, packets, provider calls, and exports.

### Before Scaling Beta

- [ ] Five lawyers have imported real/safe matters, used source-linked readiness, and given structured trust feedback.
- [ ] At least ten hearing readiness packet tests have been compared against manual preparation.
- [ ] Cost per active matter, packet, provider call, upload, and AI action is measured.
- [ ] API, CE/MCP, file processing, Atlas, provider, payment, and token-cost dashboards exist.
- [ ] Stronger RBAC, memberships, seat assignment, matter access policy, and audit logs are prioritized only if beta usage proves the need.
- [ ] Provider terms are reviewed for storage, display, caching, transformation, attribution, commercial beta use, and failure handling.
- [ ] DPIIT recognition is done or in progress; Startup India Seed Fund, AWS Activate Portfolio, GitHub for Startups, and other higher-effort programs are pursued only after the pilot story is credible.

### Final Go / No-Go Question

- [ ] If a lawyer uploads a real active matter today, OmInsights can protect it, explain every readiness claim with sources or uncertainty, export/delete it on request, support the user during an incident, invoice correctly if paid, and measure the cost of serving that matter.

If this last checkbox is not true, stay in demo or controlled real-data beta. Do not call it paid/scaling beta yet.
