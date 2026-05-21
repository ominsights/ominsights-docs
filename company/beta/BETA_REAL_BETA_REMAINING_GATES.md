# OmInsights Real Beta Remaining Gates

Status: Action checklist after browser/home prep
Last updated: 2026-05-08
Scope: What still must happen before demo beta, real lawyer data beta, paid
beta, and scaling beta

Use this as the working checklist. Detailed runbooks remain in this folder for
provider-specific steps.

## Gate 0: Safe Demo Beta

Allowed now with controlled demo/safe data.

Requirements already satisfied:

- [x] Domain owned: `ominsights.in`.
- [x] Branded email works.
- [x] Public trust site is live.
- [x] Public trust pages exist.
- [x] Public and private aliases are routed.
- [x] GitHub core repos are private.
- [x] MongoDB Atlas safe-demo cluster exists in Mumbai.
- [x] Razorpay test keys exist for test integration.

Do not use real privileged lawyer matter data in this gate.

## Gate 1: Real Lawyer Data Beta

Required before inviting real lawyers to upload/use live matter data.

Founder/professional:

- [x] Prepare CA/lawyer review and coordination packet.
- [ ] Line up CA/CS and Indian tech lawyer using
  [CA_LAWYER_REVIEW_AND_COORDINATION_PACKET.md](../legal-admin/CA_LAWYER_REVIEW_AND_COORDINATION_PACKET.md).
- [ ] Decide entity path and exact proposed legal name.
- [ ] Confirm registered office/business address posture.
- [ ] Confirm whether real-data beta happens before incorporation; if yes, keep
  it founder-supervised, non-paid, and contract-light.
- [ ] Resolve Zoho data-center posture: request migration to India or recreate
  the Zoho org/account in an India data center before relying on it as the
  long-term identity spine for real lawyer data. Migration email and official
  form were submitted on 2026-05-07 for United States `US` to India `IN`.
  The scheduling reply was sent on 2026-05-07, requesting Monday, May 11, 2026
  at 10:00 PM IST. This remains open until Zoho confirms and completes the
  migration.
- [ ] Set Zoho account/user timezone to India/Asia-Kolkata during
  founder-authenticated cleanup.
- [ ] Complete provider tenant/control-plane region sanity check for Zoho, AWS,
  MongoDB Atlas, Razorpay, GitHub, AI providers, analytics, and support tools.
  Record any mismatch between display country, billing country, tenant data
  center, runtime region, and invoice/tax country.
- [ ] Lawyer reviews trust pages and beta pilot agreement.
- [ ] CA/CS reviews incorporation, GST timing, current account, Razorpay live,
  and statutory calendar.
- [ ] IP/trademark professional or founder completes official IP India search.

Trust/legal:

- [ ] Finalize no-legal-advice language in website, app UI, emails, ToS, and
  readiness packets.
- [ ] Finalize AI verification language for all generated outputs.
- [ ] Finalize DPDP-style consent notice and privacy request workflow.
- [ ] Finalize deletion/export workflow and response owner.
- [ ] Finalize breach/incident workflow.
- [ ] Confirm no privileged text in logs, telemetry, analytics, support exports,
  or issue trackers.
- [ ] Confirm no beta matter data is used for model training.

Infrastructure:

- [ ] Refresh AWS Activate request and India/APJ credit options.
- [ ] Complete AWS account only after credit hygiene gate is cleared.
- [ ] Configure AWS root MFA, alternate contacts, budgets, and Basic support.
- [ ] Set `ap-south-1` as default working region.
- [ ] Configure Secrets Manager/SSM for app secrets.
- [ ] Configure CloudWatch retention defaults.
- [ ] Configure S3 upload buckets with encryption, public access block, and
  lifecycle.
- [ ] Upgrade MongoDB Atlas or otherwise establish backup/restore posture.
- [ ] Complete one Atlas restore drill.
- [ ] Tighten MongoDB app DB privileges where practical.
- [ ] Restrict production network access to app egress/private path, not founder
  home IP.
- [ ] Verify Atlas indexes needed by Business Service.

Code/release:

- [ ] Run the targeted pre-launch stability sweep from
  [OMINSIGHTS_TESTING_AND_PRODUCTION_HARDENING_PLAYBOOK.md](../../operations/OMINSIGHTS_TESTING_AND_PRODUCTION_HARDENING_PLAYBOOK.md):
  boot every service from documented examples, hit every user-facing endpoint,
  verify no 500s, run the full register -> business -> Legal matter -> CNR
  import -> document link -> Ask AI -> readiness packet -> subscription ->
  checkout journey, verify mobile and desktop page loads, verify navigation,
  and verify helpful error states.
- [ ] Run the focused Business Mode and Legal tests and record the current
  passing count in the release QA report.
- [ ] Run payment scoped tests with Razorpay test keys.
- [ ] Run document service scoped tests.
- [ ] Run UI production build.
- [ ] Verify logs do not expose secrets, tokens, provider payloads, or
  privileged matter text.

Operations:

- [ ] Create one beta user register with access control.
- [ ] Create one incident/support register.
- [ ] Create deletion/export tracker.
- [ ] Create pilot scope for first 3-5 lawyers.
- [ ] Define founder response SLA for support, privacy, security, and grievance
  emails.
- [ ] Define cleanup process for a pilot user and run it once on test data.

## Gate 2: Paid Beta

Required before collecting money.

Company/payment:

- [ ] Incorporate or otherwise finalize lawful contracting party.
- [ ] Open company current account.
- [ ] Confirm GST registration or written CA-approved stance.
- [ ] Confirm SAC/accounting code and GST place-of-supply logic.
- [ ] Confirm invoice number series and refund/credit-note process.
- [ ] Complete Razorpay Indian mobile OTP.
- [ ] Complete Razorpay KYC.
- [ ] Use company bank/current account for settlement.
- [ ] Keep live keys in AWS Secrets Manager/SSM, not docs or local notes.

Razorpay KYC packet:

- [ ] Exact legal name.
- [ ] Business PAN.
- [ ] Date of incorporation.
- [ ] Certificate of Incorporation.
- [ ] MOA/AOA.
- [ ] Board Resolution or POA for authorized signatory.
- [ ] Registered office proof.
- [ ] Authorized signatory PAN/address proof.
- [ ] UBO/shareholder declarations where required.
- [ ] Company current account proof.
- [ ] GSTIN or CA-approved written stance.
- [ ] Live website with pricing/beta, terms, privacy, consent, refund, and
  contact/grievance pages.

Payment product:

- [ ] Payment order creation is server-side.
- [ ] Checkout success callback is not entitlement truth.
- [ ] Webhook signature validation uses raw request body.
- [ ] Provider event idempotency is implemented.
- [ ] Duplicate webhook handling is tested.
- [ ] Complete one live Razorpay test-mode E2E with provider test keys:
  checkout/order creation, signed webhook verification, idempotency/replay,
  entitlement transition, and bad-signature negative test.
- [ ] Failed payment, late authorization, refund, cancellation, and repeated
  webhook flows are tested.
- [ ] Paid plan limits are visible in UI and enforced in Business Service.
- [ ] Founding/beta grants are explicit records, not manual DB hacks.
- [ ] Existing beta/founding users have explicit grants before payment goes
  live so they do not fall back to Free.

Finance/tax:

- [ ] Manual GST invoice template approved by CA.
- [ ] Reconciliation process exists.
- [ ] GST return workflow exists.
- [ ] Vendor invoices are collected.
- [ ] Foreign vendor tax treatment reviewed for AWS/OpenAI/Anthropic/MongoDB and
  other non-India services.

## Gate 3: Scaling Beta

Required before broadening beyond tightly supervised pilots.

- [ ] Observability dashboards for API errors, CE failures, file-processing
  failures, provider latency, packet latency, token cost, Atlas latency, queue
  failures, and payment webhooks.
- [ ] Per-action cost events for query, upload, import, packet generation,
  provider calls, token use, and exports.
- [ ] P95 latency review before adding snapshot/cache/read-model complexity.
- [ ] RBAC hardening for memberships, seats, one-active-AI-generation-per-seat,
  and matter access policy.
- [ ] Data export/delete drills with real beta accounts.
- [ ] Provider terms review for commercial beta use.
- [ ] Professional indemnity/cyber quote reviewed.
- [ ] GitHub true organization migration planned if collaborators or branch
  protection become necessary.
- [ ] S3/CloudFront migration planned only if AWS routing/prod deployment needs
  it.

## What Can Still Be Done Now Without Waiting

Founder-approved order:

1. [x] Prepare CA/lawyer review packet using the live site URLs and current
   docs.
2. [ ] Run product/code scoped tests before any external real-data beta invite.
3. [ ] Refresh AWS Activate and MongoDB for Startups applications against the
   reviewed story, current public site, branded email, and code readiness state.

High ROI supporting work:

- [ ] Create the beta user register in the chosen private tracker.
- [ ] Create the incident/support/deletion/export tracker.
- [ ] Store Razorpay test keys in the chosen local/staging secret store and wire
  test-mode payment integration.
- [ ] Recheck GitHub Dependabot counts after graph propagation.
- [ ] Complete official IP India trademark search when OTP/CAPTCHA access is
  available.
- [x] Zoho data-center migration request sent from `founder@ominsights.in` to
  `migrations@zohoaccounts.com` on 2026-05-07, and the official Zoho DC
  migration form was submitted for India `IN`.
- [x] Reply to Zoho with a preferred migration date/time. Zoho says migration
  can take up to 48 hours, is usually run Mondays through Thursdays, and Zoho
  apps should not be used during migration. Requested Monday, May 11, 2026 at
  10:00 PM IST from `founder@ominsights.in`.
- [ ] Wait for Zoho schedule confirmation, then keep Zoho app usage frozen
  during the confirmed migration window and keep Porkbun DNS access ready.
- [ ] Change visible Zoho timezone from `America/New_York` to India/Asia-Kolkata
  when the founder is available for MFA.

Parallel demo rule:

- [ ] Local demos are allowed in parallel with safe/demo data only. Do not use
  real privileged lawyer matter data, paid promises, or production launch
  commitments until P0 real-data gates are closed.

Not worth doing now:

- [ ] Buying more domains.
- [ ] Paying for Microsoft 365.
- [ ] Paying for GitHub Team only for branch protection.
- [ ] Moving trust site from GitHub Pages to AWS before AWS credits/account are
  ready.
- [ ] Upgrading MongoDB Atlas before real-data timing is clear.
- [ ] Completing Razorpay live/KYC before entity/current account/GST readiness.
- [ ] Buying Datadog/Mixpanel/HubSpot/Intercom/paid Slack before beta usage.
- [ ] Chasing Cloudflare, Vercel, Sentry, Azure, or GitHub Enterprise credits
  before a concrete architecture need or partner route exists.

## People To Line Up

- CA/CS who understands Indian SaaS/GST, startup incorporation, ROC calendar,
  foreign vendor tax, Razorpay, and cloud invoices.
- Indian technology lawyer who can review DPDP, legal-tech disclaimers,
  pilot/beta agreement, no-legal-advice posture, AI verification, and limitation
  of liability.
- Bank RM for company current account and Razorpay settlement friction.
- IP/trademark professional if official search shows close marks or filing is
  urgent.
- AWS Activate/startup community contact only after the Activate packet is
  refreshed.

Use [CA_LAWYER_REVIEW_AND_COORDINATION_PACKET.md](../legal-admin/CA_LAWYER_REVIEW_AND_COORDINATION_PACKET.md)
for the exact questions and email templates. Founder must confirm recipients
before anything is sent.

## Founder Regret Check

The work that prevents tomorrow's regret is now clear:

- Do not let real lawyer data enter free/demo infra without backups and restore.
- Do not collect money before entity/current account/GST/invoice/Razorpay live
  are clean.
- Do not burn AWS credits by activating/spending before the Activate request is
  ready.
- Do not publish home address or unreviewed legal promises.
- Do not store secrets or KYC artifacts in docs.
- Do not sell unlimited AI or unlimited document processing.
- Do not let a personal Gmail/card/account become the long-term company spine.
- Do not let a US-hosted Zoho tenant become the permanent company identity
  spine when the startup is India-first by birth.
