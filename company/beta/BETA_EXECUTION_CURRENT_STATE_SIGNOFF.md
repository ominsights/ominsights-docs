# OmInsights Beta Execution Current State And Signoff

Status: Founder/browser execution signoff snapshot
Last updated: 2026-05-08
Scope: What is done, what was verified, and what must not be forgotten before
real beta

This is the concise current-state handoff for future agents. The detailed
provider runbooks remain in this folder as references.

## Executive State

OmInsights now has a credible zero-cost India-first beta trust surface:

- Domain owned: `ominsights.in`.
- Branded email live through Zoho Mail Free.
- Public and private aliases routed into the founder mailbox.
- SPF, DKIM, DMARC, MX, and inbound/outbound mail were tested.
- Trust site is live at `https://ominsights.in/`.
- GitHub bootstrap account is branded, core repos are private, 2FA is enabled,
  and major Dependabot remediation has been merged.
- MongoDB Atlas is live for safe demo data in AWS Mumbai.
- Razorpay test account exists and test keys are founder-held.
- AWS account activation is intentionally paused before OTP/payment to preserve
  AWS Activate credit hygiene.

Founder judgment: this is strong pre-beta prep, but it is not yet real lawyer
data beta readiness. The remaining blockers are external dependency and
production-readiness gates, not more domain/email/browser busywork.

2026-05-08 code/config audit addendum: security and configuration hygiene is no
longer the major operational gap. The current controlled paid/beta readiness
score is 8.8/10 after secrets map completion, security pattern documentation,
startup validation, UI demo-credential removal, hardcoded-doc-secret cleanup,
and expanded log redaction. Broad open production readiness is still closer to
7.8-8.2/10 until live Razorpay test-mode E2E, target AWS SSM/Secrets Manager
preflight, and founding/beta access grants are verified.

## Browser-Verified State

Verified in Chrome and Browser Use during the execution/signoff pass:

- `https://ominsights.in/` loads the public trust site over the domain.
- Public trust pages returned HTTP 200 for home, pricing, privacy, consent,
  terms, refund, contact, robots, and sitemap during the final status sweep.
- Chrome shows the live site with responsive/device-toolbar inspection active;
  navigation exposes Beta Access, Privacy, Consent, Terms, Refunds, and Contact.
- The live site positions OmInsights as source-linked matter readiness for
  Indian litigation teams.
- The live site includes visible no-legal-advice, AI verification, no-training
  by default, deletion/export, support/contact, and pre-beta status language.
- Razorpay account is created under the company billing alias and is paused at
  Indian mobile contact verification for full onboarding.
- Razorpay test keys were generated from the test-key modal; key values are not
  stored in repo docs or chat.
- MongoDB Atlas had previously been verified in-browser with two DB users and a
  non-broad IP allowlist.
- CA/lawyer coordination packet now exists with exact review questions and
  email templates for the next external step.
- Zoho organization profile shows `OmInsights` on Mail Free with the branded
  super-admin email. Browser audit corrected the user/profile country to India
  and custom `user_country` to `IN`, but Zoho Accounts still showed the account
  in the United States data center and Zoho Mail Admin still showed timezone
  `America/New_York`. This must be migrated to India or recreated in India, and
  timezone should be changed to India/Asia-Kolkata, before Zoho becomes the
  long-term identity spine for real-data or paid beta.

Do not infer live payment readiness from Razorpay test keys. Test keys are only
for dev/test integration.

The browser audit intentionally did not open or copy secret-bearing pages such
as API keys, passwords, OTP screens, KYC upload screens, card/bank details, or
provider recovery-code screens.

## Completed High-Value Decisions

- Domain: buy only `ominsights.in`; skip `.ai`, `getominsights.com`, and `.com`
  chase during MVP.
- Registrar: Porkbun was cheapest/clean enough for MVP.
- Email: Zoho Mail Free now; delay Microsoft 365 until paid beta or team need.
- Zoho geography: keep using current Zoho for safe demo continuity, but request
  India data-center migration or recreate in India before real-data/paid beta;
  also fix the visible timezone during founder-authenticated cleanup.
- Provider geography audit: do not repeat the Zoho miss. For every core vendor,
  check display country, billing country, tenant/control-plane data center,
  runtime region, and invoice/tax country before real-data beta.
- Website: GitHub Pages now; move to S3/CloudFront only after AWS account,
  budgets, ACM, and production routing are ready.
- GitHub: keep current `github.com/ominsights` user account for speed; migrate
  to exact-brand organization later in a planned window.
- AWS: pause before OTP/payment; refresh Activate packet and India/APJ credit
  routes first.
- MongoDB: free Atlas Mumbai cluster is allowed only for safe demo data.
- Razorpay: test keys now; live/KYC later after Indian mobile/entity/GST/current
  account/CA/lawyer readiness.
- Product posture: source-linked matter readiness, not generic legal AI.
- Legal posture: OmInsights is a productivity/readiness tool, not legal advice.

## Accounts And Ownership State

Do not put secret values in this document.

- Registrar/domain: `ominsights.in` purchased, registrar MFA founder-confirmed,
  recovery codes founder-held only.
- Email: Zoho Mail Free active for `ominsights.in`.
- First mailbox: `founder@ominsights.in`.
- Public aliases: `hello@`, `support@`, `privacy@`, `security@`, `billing@`,
  and `grievance@`.
- Private aliases: `aws-root@`, `cloud-admin@`, `mongo-admin@`,
  `github-admin@`, `legal@`, and `accounts@`.
- GitHub: `https://github.com/ominsights` is a user account, not a true org.
- MongoDB Atlas owner alias: `mongo-admin@ominsights.in`.
- Razorpay account alias: `billing@ominsights.in`.
- AWS planned root alias: `aws-root@ominsights.in`; signup paused before OTP.

## Infrastructure State

MongoDB Atlas safe-demo setup:

- Organization: `OmInsights`.
- Project: `ominsights-beta`.
- Cluster: `ominsights-beta-ap-south-1`.
- Provider/region: AWS Mumbai / `ap-south-1`.
- Tier: free, no sample dataset.
- Control-plane posture: org MFA requirement enabled.
- DB users: separate admin/control and app runtime users.
- App DB user: restricted to the Mumbai beta cluster.
- Network access: founder current IP allowlist only; no observed broad
  `0.0.0.0/0`.

Not ready for real lawyer data:

- No backup-capable production posture yet.
- No restore drill yet.
- App DB user still needs tighter scope before real data where practical.
- Production app egress/private network path is not configured.
- Secrets Manager/SSM wiring is not done.
- Business Service index verification against the target DB is not done.

## Security And Compliance State

Good enough for pre-beta:

- Domain, email, DNS, site, GitHub, MongoDB, and Razorpay test ownership are
  company-branded where possible.
- No API keys, DB passwords, OTPs, recovery codes, bank details, or KYC docs are
  stored in repo docs.
- Trust pages exist and are live.
- Website does not publish unverified company/GST/security-certification claims.
- Public copy avoids "AI lawyer" and legal advice language.

Still required before real lawyer data:

- Lawyer review of Terms, Privacy, Consent, Refund, Contact/Grievance, beta
  pilot agreement, no-legal-advice copy, liability cap, deletion/export, and
  incident posture.
- CA/CS review of incorporation, GST, invoices, current account, Razorpay live,
  foreign vendor tax, TDS/reverse charge/equalisation levy applicability, and
  statutory calendar.
- Founder review of Zoho account/company profile country or region and any
  public/provider business profile fields after legal address posture is
  approved. Specifically, resolve the current Zoho data-center mismatch.
- Confirm public business address posture without exposing founder home address.
- Confirm data retention schedule and DPDP request workflow in operations.

## Code And Product State

This browser/home setup did not change app code. The later 2026-05-08
security/config audit hardened env examples, startup validation, log redaction,
and UI credential hygiene. Before real data beta, code must still pass the
targeted stability gate:

- Business Mode and Legal focused tests, with the current passing count recorded
  in the release QA report.
- Angular production build. One pre-existing workspace SCSS budget warning is
  cosmetic and not a launch blocker.
- Browser QA for registration, business creation, Legal matter creation, CNR
  import, matter detail, document linking, Ask AI, readiness packet, Plan &
  Usage, and payment test flow.
- Mobile and desktop page-load verification for every user-facing page.
- Navigation verification for every user-visible link.
- Error-state verification: helpful messages only, no stack traces, provider
  payloads, privileged text, or secret-like values.
- CE/MCP health checks, while keeping Legal readiness default deterministic
  until Phase 3 is explicitly approved.
- Log/telemetry checks to ensure privileged text and secrets are not emitted.

Do not spend this pre-launch pass on a full pattern-compliance sweep. Avoid
refactoring working code for style, splitting long but functioning files,
adding indexes for future queries, or fixing internal naming inconsistencies
that users and operators cannot see. Ship after the targeted stability sweep
passes, then let Fix-on-Touch handle the rest as Phase 3 touches those files.

## Signoff Judgment

From a startup operator view, the browser/home work that was worth doing now is
done or deliberately blocked:

- Nothing high-value remains in domain/email/basic trust setup that should cause
  regret tomorrow.
- The right cost-saving calls were made: one `.in` domain, Zoho Free, GitHub
  Pages, free Atlas for demo only, Razorpay test keys only, AWS paused for
  credits.
- The new high-value finding is Zoho data-center/timezone posture: display
  country is India now, but the account itself still needs India data-center
  migration or recreation and timezone cleanup before paid/real-data beta.
- The remaining blockers are real business formation, professional review,
  Zoho India data-center cleanup, mobile/KYC, production
  secrets/networking/backups, and code release gates.

## Correct Next Sequence

Founder-approved sequence after this signoff:

1. Send the CA/lawyer review packet after founder confirms recipients.
2. Run code-side real beta gates and fix release blockers.
3. Refresh AWS Activate and MongoDB startup-credit applications.

Local demos may run in parallel on the existing local setup, but only with
safe/demo data. Do not use real privileged lawyer matter data, paid promises, or
production launch commitments during these demos.

Do not spend more founder time polishing provider accounts until the CA/lawyer
review packet and code-side real beta gates are moving.
