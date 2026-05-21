# OmInsights Beta Execution Progress

Status: Active execution tracker for the browser/home checklist
Last updated: 2026-05-06
Owner: Founder with Codex support

This tracker executes the `Can Do From Browser Or Home` section of
`../BETA_READINESS_PREP_CHECKLIST.md`. It records what is complete, what is
blocked on a founder decision, and what must be done manually in a browser.

Future agents should start with:

- [Beta execution docs README](./README.md)
- [Current state and signoff](./BETA_EXECUTION_CURRENT_STATE_SIGNOFF.md)
- [Real beta remaining gates](./BETA_REAL_BETA_REMAINING_GATES.md)
- [CA, lawyer, and coordination packet](../legal-admin/CA_LAWYER_REVIEW_AND_COORDINATION_PACKET.md)

## Current Decision State

- [x] Founder decision made: use a lean scalable MVP strategy.
- [x] Founder decision made: `ominsights.in` is the only domain worth buying
  when domain ownership becomes necessary.
- [x] Domain purchased: `ominsights.in` is now the India-first trust anchor for
  OmInsights beta setup.

Domain decision:

```text
Use ominsights.in for public DNS, branded email, website publishing, Razorpay
review, and startup-program credibility.
Do not buy getominsights.com right now; not needed for India-first MVP.
Skip ominsights.ai pre-revenue.
Do not chase ominsights.com because it is already registered and likely premium-priced.
```

Current execution mode:

```text
Post-domain activation mode.
Branded email, DNS, trust website, and GitHub bootstrap hardening are now mostly
closed. Continue with founder-only MFA/recovery-code checks, private role
aliases, MongoDB, Razorpay test mode, and startup-program readiness. AWS account
creation is intentionally paused at email OTP for maximum AWS Activate credit
hygiene. Before completing AWS OTP/payment, prepare or refresh the AWS Activate
request and check current AWS startup/India/APJ credit offers. Stop at any
payment, subscription, KYC, OTP/CAPTCHA, recovery-code, password, or live
financial activation boundary unless the founder explicitly confirms the action.
```

No-spend prep state:

```text
Domain ownership, branded email, public trust website, GitHub Pages domain
verification, HTTPS certificate approval, and HTTPS enforcement are ready.
Remaining public/security closeout is mostly founder-owned MFA/recovery and
mailbox testing.
```

Founder-approved next sequence:

```text
1. Send CA/lawyer review packet after founder confirms recipients.
2. Run code-side real beta gates and fix release blockers.
3. Refresh AWS Activate and MongoDB startup-credit applications.

Local demos can run in parallel on safe/demo data only.
```

## Progress

| Order | Checklist Item | Status | Notes |
| --- | --- | --- | --- |
| 1 | Buy or confirm OmInsights domain and lock registrar MFA | Domain purchased; registrar MFA founder-confirmed | `ominsights.in` purchase confirmed on 2026-05-06. Porkbun order/receipt `10273411` shows successful 1-year domain registration for `$7.83 USD`; domain management shows expiry `2027-05-06`. Domain row shows locked status. Founder confirmed Porkbun MFA is enabled; recovery codes must stay only in the founder password manager and must not be stored in repo docs or chat. |
| 2 | Set DNS owner account recovery, auto-renewal, and access sharing | Security mostly closed; renewal/payment confirmation still founder-owned | Domain lock is visible in Porkbun and DNS is controlled. Registrar login notifications are enabled. Founder confirmed Porkbun MFA is enabled. Auto-renew appears enabled from the registrar UI, but founder should still confirm domain-level renewal settings and payment method in private. |
| 3 | Create company email workspace | Email complete for safe demo; India data-center/timezone cleanup pending | Microsoft 365 Business Basic was reviewed but delayed to avoid paid recurring spend. Founder decision on 2026-05-06: use Zoho Mail Free for MVP. Zoho organization/domain setup is complete for `ominsights.in`; first mailbox is `founder@ominsights.in`; Zoho reports setup complete. Browser audit corrected user/profile country to India and custom `user_country` to `IN`, but Zoho Accounts still showed the account in the United States data center and Zoho Mail Admin still showed timezone `America/New_York`. Before real-data or paid beta, request Zoho India data-center migration or recreate the org in the India data center and set timezone to India/Asia-Kolkata. |
| 4 | Configure SPF, DKIM, DMARC, MX, and recovery email routing | Complete: DNS verified by Zoho, external lookup, and live mailbox tests | Porkbun DNS now has Zoho verification TXT, Zoho MX records, Zoho SPF, Zoho DKIM, and DMARC monitoring. Zoho DNS Mapping showed "All the records have been verified successfully" on 2026-05-06; external `dig` lookups also returned MX, SPF, DKIM, and DMARC records. Public aliases created: `hello@`, `support@`, `privacy@`, `security@`, `billing@`, and `grievance@`, all routed to `founder@ominsights.in`. Live inbound tests from the OmInsights Gmail bootstrap account landed for `founder`, `hello`, `support`, `privacy`, `security`, `billing`, and `grievance`. Live outbound test from `founder@ominsights.in` to Gmail was received. |
| 5 | Publish basic website and trust pages | Complete for MVP trust surface; legal/founder copy review still required before real data beta | Website/trust drafts and deployable static files were consolidated into the external GitHub Pages website repo: landing, pricing/beta, contact/grievance, privacy, DPDP consent, terms, refund/cancellation, 404, robots, sitemap, and CSS. Published zero-cost via GitHub Pages in public repo `ominsights/ominsights.github.io`. `ominsights.in` and `www.ominsights.in` DNS point to GitHub Pages; Porkbun parking and wildcard records were removed. GitHub Pages domain is verified, certificate is approved, HTTPS enforcement is enabled, and `https://ominsights.in/` serves the trust site. Public pages checked over HTTPS return 200 for home, pricing, privacy, consent, terms, refund, contact, robots, and sitemap. Founder/lawyer review remains required before real lawyer data beta. |
| 6 | Create or harden GitHub ownership | Bootstrap hardening executed; account 2FA/passkey complete; dependency remediation merged | `https://github.com/ominsights` already exists as a GitHub user account, not an organization. Use GitHub Free now and migrate to an exact-brand org later in a planned window. GitHub profile is branded, `founder@ominsights.in` is verified and primary, 2FA is enabled with passkey plus authenticator app, recovery codes were handled founder-side only, all core product repos are private, and the website repo is public only because free GitHub Pages requires it. Dependabot vulnerability alerts and automated security updates were enabled on all seven core repos and the website repo. Issues/Projects/Wiki are disabled on the public website repo. Initial open Dependabot alerts: UI 51, Context Engine 25, File Processing 5; BS, MCP servers, Infra, Channel Gateway, and website repo were zero. Remediation merged: UI PR #14 cleared GitHub's open UI alerts and `npm audit`; CE PRs #9, #10, and #11 refreshed/pinned patched dependencies and tests pass; File Processing PR #10 updated vulnerable runtime requirements and resolver checks pass. Post-merge recheck: Dependabot API reports UI 0 open alerts, but still reports the old CE 25 / FP 5 counts even though remote manifests now contain patched versions, so recheck after dependency graph propagation. Branch protection is blocked for private repos under the current free personal-account setup; do not make private code public or buy GitHub Team just for this during MVP. |
| 7 | Create AWS account or AWS Organization | Paused at AWS email OTP for credit hygiene | Drafted `AWS_ACCOUNT_BROWSER_RUNBOOK.md` and post-domain closeout steps. AWS signup was started with root email `aws-root@ominsights.in` and account name `OmInsights`; AWS sent an email verification code. Do not complete OTP, payment card, support plan, or account activation until the AWS Activate application packet is refreshed and current AWS startup/India/APJ credit options are checked. Recommendation remains: AWS Organization from day one with tiny account count, `ap-south-1` default, root MFA, alternate contacts, budgets, and no root access keys. |
| 8 | Create MongoDB Atlas organization/project | Complete for safe demo/free-tier setup; real-data hardening still pending | Atlas setup was started with `mongo-admin@ominsights.in`. Organization `OmInsights` exists, project was renamed to `ominsights-beta`, and org-level MFA requirement was enabled. Free cluster setup was created as AWS Mumbai/ap-south-1, name `ominsights-beta-ap-south-1`, `$0/hour`, no sample dataset, and no automated security setup. Database users exist for admin/control tasks (`ominsights_beta_admin`, atlasAdmin) and app runtime (`ominsights_beta_app`, read/write, restricted to the Mumbai beta cluster). Network access is limited to the founder's current IP allowlist entry, not broad `0.0.0.0/0`. Free tier is acceptable only for safe demo data; real lawyer data still needs backup/restore posture, tighter app DB privileges, production network access, secret storage, index verification, and a restore drill. |
| 9 | Create Razorpay test-mode account and collect KYC requirements | Test account created; test keys founder-held; live/KYC blocked | Razorpay signup was started with `billing@ominsights.in`, country set to India, and test API keys were generated from the test-key modal. Key values are founder-held only and must not be pasted into chat or docs. Full onboarding is blocked until the founder has an Indian mobile number for OTP. Live payments still wait until company/GST/current-account/invoice/webhook gates are clean. Updated `RAZORPAY_TEST_MODE_AND_LIVE_READINESS_RUNBOOK.md` with the later-stage Indian private limited KYC packet. |
| 10 | Prepare Startup India/DPIIT materials | Drafted; application waits for incorporation/company proof | Drafted `STARTUP_INDIA_DPIIT_AND_UDYAM_PREP.md` with business brief, innovation statement, product summary, document checklist, benefits, and timing. Noted official-source threshold mismatch to verify at filing time. |
| 11 | Register Udyam/MSME after incorporation | Prepared; waits for entity/PAN/GSTIN/signatory details | Included Udyam/MSME preparation in `STARTUP_INDIA_DPIIT_AND_UDYAM_PREP.md`. Official portal says registration is free; company/LLP filing needs organization/signatory GSTIN/PAN/Aadhaar route. |
| 12 | Search IP India trademark database | Partially complete; official search remains human-gated | Official portals located. New search requires OTP login; old search is captcha-gated. No general-web exact conflict found, but official search still needs manual completion or founder-provided OTP session. |
| 13 | AWS Activate Founders application materials | Drafted; application delayed until credibility surface is ready | Drafted `STARTUP_CREDITS_APPLICATION_PREP.md`. AWS Founders is likely the first cloud-credit target after domain, branded email, working website, AWS account, product story, and founder profile are aligned. |
| 14 | MongoDB for Startups materials | Drafted; application delayed until Atlas/company surface is ready | Drafted `STARTUP_CREDITS_APPLICATION_PREP.md`. Apply after Atlas org exists, branded email works, website is live, and OmInsights story is stable. |
| 15 | Notion/Linear/Slack/PostHog/Sentry only as needed | Ready | Drafted `MVP_OPS_STACK_RECOMMENDATION.md`. Recommendation: Zoho Mail Free + GitHub first, PostHog/Sentry only when beta usage/errors justify them, skip Datadog/Mixpanel/HubSpot/Intercom/paid Slack for beta. |
| 16 | Beta user register, incident log, support labels, deletion/export tracker | Ready | Drafted `BETA_OPERATIONS_TEMPLATES.md` with beta user register, pilot matter register, support register, incident log, deletion/export tracker, payment conversion tracker, cost observation tracker, and Zoho support-label guidance. |
| 17 | No-training/no-legal-advice/AI-verification snippets | Ready for lawyer review | Initial snippets were consolidated into the external trust-site repo; beta/pilot agreement terms drafted in `BETA_PILOT_AGREEMENT_TEMPLATE.md`; lawyer review still required before real data beta. |
| 18 | AWS budget alarms, log retention, S3 lifecycle, Atlas backups, cost tags | Ready | Drafted `INFRA_COST_AND_SECURITY_GUARDRAILS.md` with AWS budgets, cost tags, CloudWatch retention, S3 lifecycle posture, Secrets Manager/SSM split, Atlas backup guardrails, and AI cost-event contract. |
| 19 | Manual invoice format draft | Ready for CA review | Drafted `MANUAL_GST_INVOICE_TEMPLATE.md` with GST invoice fields, tax summary options, payment references, refund/credit note register, and CA review checklist. |
| 20 | Private company role aliases | Complete for MVP routing | Created and routed private role aliases into `founder@ominsights.in`: `aws-root@`, `cloud-admin@`, `mongo-admin@`, `github-admin@`, `legal@`, and `accounts@`. Sent one routing test to all six aliases from the OmInsights Gmail bootstrap account; Zoho received six matching messages. Use these for cloud/admin/professional workflows instead of personal Gmail where provider sign-up supports it. |
| 21 | Post-domain closeout sequence | Ready | Drafted `POST_DOMAIN_PURCHASE_CLOSEOUT_CHECKLIST.md`, the master checklist to run after `ominsights.in` is purchased so email, DNS, website, GitHub, AWS, MongoDB, Razorpay test mode, and startup-program readiness can close in order. |
| 22 | CA/lawyer/external review coordination packet | Ready to send after founder recipient confirmation | Drafted `CA_LAWYER_REVIEW_AND_COORDINATION_PACKET.md` with the current public URLs, review questions, expected deliverables, and email templates for CA/CS, lawyer, bank/Razorpay, IP/trademark, AWS Activate, and MongoDB startup-credit contacts. Do not send without founder-confirmed recipients and do not attach secrets, KYC, bank details, or customer data. |

## What Can Continue After Domain Purchase

These items are prepared and can now move from drafting to activation in order:

- [x] Draft and refine website pages, trust pages, beta terms, privacy, DPDP
  consent, refund/cancellation, contact/grievance, AI disclaimers, and pilot
  agreement.
- [x] Convert website/trust drafts into a deployable static site bundle and
  publishing runbook.
- [x] Prepare Zoho Mail Free setup steps and DNS records, while leaving exact
  activation blocked on account verification and provider-generated DNS values.
- [x] Prepare AWS account structure, budget alarms, IAM/root-MFA posture,
  ap-south-1 defaults, log retention, S3 lifecycle, and startup-credit copy.
- [x] Prepare MongoDB Atlas organization/project naming, region/tier decision, IP
  access posture, backup/restore recommendations, and startup application copy.
- [x] Prepare GitHub organization settings, branch protection, secret scanning,
  Dependabot, and security posture.
- [x] Prepare Razorpay test/live readiness, required public pages, invoice fields,
  webhook truth contract, and GST/CA review list.
- [x] Prepare beta user register, incident log, support workflow, deletion/export
  tracker, cost tracker, and manual invoice template.
- [x] Continue official-source research and capture edge cases that do not require
  OTP/CAPTCHA or professional filings.
- [x] Prepare post-domain closeout checklist so domain, email, DNS, website,
  GitHub, AWS, MongoDB, Razorpay test mode, and startup-program readiness can
  close quickly after purchase.

Items that still need founder approval, payment, tenant creation, or provider
values:

- Founder-private recovery-code storage, backup email, renewal payment, and
  periodic security review for Porkbun/Zoho/GitHub.
- AWS browser activation using the branded role aliases. Razorpay test account is
  created, but full onboarding/live activation is blocked on Indian mobile OTP,
  entity, GST/current account, KYC, and CA/lawyer review.
- MongoDB Atlas is complete only for safe demo/free-tier setup. Real lawyer
  data still needs backup-capable posture, restore drill, tighter DB roles,
  production network access, and Secrets Manager/SSM wiring.
- GitHub Pages apex HTTP redirect rechecked: `http://ominsights.in/` now returns
  `301` to `https://ominsights.in/`.
- Razorpay live review surface with company/domain policies.
- Startup program applications where branded domain/company email improves
  credibility.

## Manual Browser Actions Prepared So Far

### Founder Dependencies

Prepared on 2026-05-06:

- [Founder dependencies tracker](./FOUNDER_DEPENDENCIES.md)

Use this file for anything Codex cannot safely complete without founder
payment, approval, OTP/CAPTCHA, domain/DNS ownership, public pricing copy,
public business address posture, or external CA/lawyer/bank/provider action.

### Website And Trust Page Drafts

Prepared on 2026-05-06:

- Website drafts and deployable trust site bundle now live in the external
  GitHub Pages website repo.
- [Trust site publishing runbook](../domain-email/TRUST_SITE_PUBLISHING_RUNBOOK.md)

Publishing blockers:

- Founder/lawyer approval of trust-site copy before real data beta.
- Founder approval of public pricing/beta wording.
- Founder/CA/lawyer decision on public business address.
- Lawyer review before real lawyer data beta.

Current founder call: use zero-cost static hosting first. Published via GitHub
Pages at `https://ominsights.in/`; move to AWS S3 + CloudFront later once the
AWS account, budgets, ACM, and routing posture are ready.

Local browser check completed on 2026-05-06 for `index.html`, `pricing.html`,
`contact.html`, `privacy.html`, `terms.html`, `refund.html`, and
`consent.html`. Navigation works and required trust pages are discoverable from
the top nav.

### GitHub Organization

Prepared on 2026-05-06:

- [GitHub organization security runbook](../infrastructure/GITHUB_ORG_SECURITY_RUNBOOK.md)

Current observed state: `ominsights` exists as a GitHub user account and the
core repos already point there. Dependabot alerts and automated security updates
are enabled on all seven core repos. Use GitHub Free now; do not buy Team or
Enterprise unless a specific control is blocked. Branch protection for private
repos is blocked under the current free personal-account setup, so use
disciplined workflow now and upgrade only when collaborators/CI/compliance make
enforcement worth the cost. Account email is now branded with
`founder@ominsights.in`, while Gmail remains a backup. P0 backend exposure risk
is closed because `om-insights-business-service` is private. Dependency
remediation has been merged for UI, Context Engine, and File Processing; UI
alerts are closed in GitHub, while CE/FP may need Dependabot graph propagation.
Longer-term clean company path: rename the current user away from `ominsights`,
create a real `ominsights` organization, and transfer repos as-is in a planned
migration window.

### AWS Account Setup

Prepared on 2026-05-06:

- [AWS account browser runbook](../infrastructure/AWS_ACCOUNT_BROWSER_RUNBOOK.md)

Current recommendation: use an AWS Organization from the beginning but keep it
tiny, target `ap-south-1`, use `aws-root@ominsights.in`, enable root MFA, set
alternate contacts, create budgets immediately, and delay AWS paid activation
until the AWS Activate packet is ready.

Current AWS credit hygiene gate: AWS signup is paused at the email OTP sent to
`aws-root@ominsights.in`. Before completing OTP/payment, refresh the Activate
application copy, check current AWS Activate Founders/Portfolio requirements,
look for any India/APJ startup-credit routes or Activate Provider options, and
prepare the founder request for the highest realistic AWS credit package. Do not
run paid AWS workloads before credits are approved and visible on the account.

### MongoDB Atlas Setup

Prepared on 2026-05-06:

- [MongoDB Atlas browser runbook](../infrastructure/MONGODB_ATLAS_BROWSER_RUNBOOK.md)

Current state: Atlas is live under `mongo-admin@ominsights.in` with organization
`OmInsights`, project `ominsights-beta`, free AWS Mumbai/ap-south-1 cluster
`ominsights-beta-ap-south-1`, org-level MFA requirement, separate admin and app
database users, and network access limited to the founder's current IP allowlist
entry. Keep documents/artifacts in S3 rather than Atlas. Demo data can use this
free cluster; real lawyer matter data should not go into it without a
backup/restore path.

Founder dependency: approve billing method and whether the first real-data beta
cluster uses a paid backup-capable tier. Before real data, tighten app DB
privileges, wire the connection string only through Secrets Manager/SSM or a
secure environment store, verify indexes, and complete one restore drill.

### Razorpay Payment Setup

Prepared on 2026-05-06:

- [Razorpay test mode and live readiness runbook](../payments/RAZORPAY_TEST_MODE_AND_LIVE_READINESS_RUNBOOK.md)

Current recommendation: use Razorpay for India-first paid beta, but separate
test-mode readiness from live payment activation. Test mode can be prepared once
domain/email/website are ready. Live payment collection should wait for the
Indian entity, current account, GST stance, public policies, invoice path, and
webhook/API-truth entitlement gates.

Founder dependency: approve timing for Razorpay sign-up, public pricing/beta
wording, business address/contact posture, and whether any bootstrap account is
temporary before company KYC.

### Startup India DPIIT And Udyam

Prepared on 2026-05-06:

- [Startup India DPIIT and Udyam prep](../legal-admin/STARTUP_INDIA_DPIIT_AND_UDYAM_PREP.md)

Current recommendation: prepare materials now, but apply after Indian entity,
PAN, registered-office posture, DSC, company email, and product/website evidence
are stable. Udyam should use only the official free portal. DPIIT is useful for
credibility and later benefits, but should not distract from controlled lawyer
usage.

Founder dependency: confirm entity type, exact legal name, authorized signatory,
registered-office posture, and CA/CS timing for DPIIT/Udyam.

### Startup Credits

Prepared on 2026-05-06:

- [Startup credits application prep](../go-to-market/STARTUP_CREDITS_APPLICATION_PREP.md)

Current recommendation: highest ROI early programs are AWS Activate Founders and
MongoDB for Startups. Prepare application copy now, but apply only after domain,
company email, website, cloud account ownership, product story, founder profile,
and Zoho India data-center posture are credible. Do not burn applications while
OmInsights still looks half-formed from the outside.

Updated free-tier/funding judgment: Cloudflare, Vercel, Sentry, Azure,
GitHub Enterprise, and similar credits are useful only after they map to a
specific beta need or partner route. Avoid starting 90-day/12-month credit
clocks or adding payment methods just because credits exist.

Founder dependency: confirm funding stage, exact public one-liner, LinkedIn
posture, AWS Activate Provider affiliation, and whether incorporation should
happen before applications.

### MVP Ops Stack

Prepared on 2026-05-06:

- [MVP ops stack recommendation](../go-to-market/MVP_OPS_STACK_RECOMMENDATION.md)

Current recommendation: keep the beta operations stack deliberately small.
Zoho Mail Free + GitHub + AWS + MongoDB are core, with Zoho data-center cleanup
before real-data/paid beta. Add PostHog and Sentry only when real beta
measurement/error triage needs them and only with scrubbed events. Delay Slack,
Linear, Vercel, Cloudflare, and Notion unless they solve a concrete operational
problem. Skip Datadog, Mixpanel, HubSpot, and Intercom for beta.

Founder dependency: decide where to maintain beta user register and approve
privacy posture for PostHog analytics/session replay and Sentry technical error
events.

### Beta Operations Trackers

Prepared on 2026-05-06:

- [Beta operations templates](./BETA_OPERATIONS_TEMPLATES.md)

Current recommendation: use one simple founder-owned tracker for the first
5-10 lawyer beta users. Track users, matters, support, incidents,
deletion/export, payment conversion, and costs. Do not store privileged matter
text, document contents, secrets, OTPs, or card details in ops trackers.

Founder dependency: choose tracker location and access control.

### Beta Pilot Agreement

Prepared on 2026-05-06:

- [Beta pilot agreement template](./BETA_PILOT_AGREEMENT_TEMPLATE.md)

Current recommendation: use a lawyer-reviewed beta pilot agreement before any
real lawyer matter data enters OmInsights. It covers no legal advice, AI
verification, no model training on beta matter data, confidentiality, retention,
deletion/export, support, paid/free pilot posture, limitations, and open legal
items.

Founder dependency: lawyer must finalize contracting party, DPDP/privacy terms,
retention windows, liability cap, governing law, support/grievance details, and
AI provider/vendor treatment.

### Infra Cost And Security Guardrails

Prepared on 2026-05-06:

- [Infra cost and security guardrails](../infrastructure/INFRA_COST_AND_SECURITY_GUARDRAILS.md)

Current recommendation: create budgets immediately, avoid indefinite logs, keep
legal text out of logs/analytics, use S3 lifecycle carefully, store secrets in
Secrets Manager/SSM, keep Atlas backup/restore posture appropriate to data
sensitivity, and track AI cost events per action.

Founder dependency: approve budget thresholds, legal-data retention posture, and
when to pay for backup-capable Atlas tier.

### Manual GST Invoice Template

Prepared on 2026-05-06:

- [Manual GST invoice template](../payments/MANUAL_GST_INVOICE_TEMPLATE.md)

Current recommendation: use only as a CA-reviewed fallback if paid beta starts
before full billing automation is polished. Do not collect money until the
contracting party, GST stance, current account, refund policy, paid beta terms,
and invoice/register process are clean.

Founder dependency: CA must confirm GSTIN, SAC/accounting code, rate,
place-of-supply logic, invoice series, filing cadence, and free beta grant
treatment.

### DNS And Email Setup

Prepared on 2026-05-06:

- [DNS and email setup checklist](../domain-email/DNS_AND_EMAIL_SETUP_CHECKLIST.md)
- [Zoho Mail Free browser runbook](../domain-email/ZOHO_MAIL_FREE_BROWSER_RUNBOOK.md)
- [Microsoft 365 email browser runbook](../domain-email/MICROSOFT_365_EMAIL_BROWSER_RUNBOOK.md)
- [Post-domain purchase closeout checklist](../domain-email/POST_DOMAIN_PURCHASE_CLOSEOUT_CHECKLIST.md)

Decision updated: Zoho Mail Free is the active MVP email path and is now live
for `ominsights.in`. First mailbox: `founder@ominsights.in`. Public beta
aliases created and routed into the founder mailbox: `hello@`, `support@`,
`privacy@`, `security@`, `billing@`, and `grievance@`. `noreply@` is deliberately
not created yet because OmInsights should not use no-reply transactional mail
until product email sending and unsubscribe expectations are designed.

Next activation blocker: request Zoho India data-center migration or recreate
the org in India before real-data/paid beta. Send/receive tests, aliases, DNS,
MFA, trust site publishing, and GitHub Pages setup are already complete for safe
demo continuity.

### Domain Purchase

Porkbun cart prepared on 2026-05-06:

| Domain | Term | Cart price | Renewal shown | Notes |
| --- | --- | --- | --- | --- |
| `ominsights.in` | 1 year | USD 7.83 | USD 7.83 | `.IN` has strict verifiable contact requirements and no WHOIS privacy guarantee. |

Cart total: USD 7.83. Porkbun shows "No refunds / no exceptions" for domain registrations and renewals, so confirm spelling before paying.

Founder browser action when the domain becomes necessary:

1. Stay on [Porkbun cart](https://porkbun.com/checkout/cart).
2. If login says invalid username/password, use `Create a New Account`.
3. Use the founder-controlled bootstrap email as the primary registrar email
   until a company-controlled registrar account is formally migrated.
4. Fill real founder registrant details in the browser only: legal name, verifiable address, city/state/PIN, country, phone code, and phone number. Do not copy these personal details into repo docs, skills, or handoff notes.
5. Leave `Company Name` blank unless the company is already incorporated and the registered-office/contact details are verifiable.
6. Choose `No` for non-transactional/marketing emails.
7. Do not add email hosting, web hosting, `.com`, `.net`, `.org`, or brand-pack upsells.
8. Stop before payment unless the founder explicitly confirms purchase.
9. After purchase, enable registrar MFA/passkey and auto-renewal.
10. Save the domain invoice/receipt for CA records.
11. Set recovery phone/email controlled by the founder, not a contractor.
12. Keep contact details verifiable, especially for `.IN`; fake or stale contact details can cause suspension/deletion by the registry.

Reference registrar checks:

- [Porkbun cart](https://porkbun.com/checkout/cart)
- [Porkbun domain search](https://porkbun.com/products/domains/)
- [Namecheap .in registration page](https://www.namecheap.com/domains/registration/cctld/in/)
- [NIXI accredited registrar list](https://rdap.nixiregistry.in/registrars/)

### Official Trademark Search

1. Open [IP India E-Services](https://ipindia.gov.in/pages/e-services).
2. Use `Trade Marks -> Before You Apply -> Search Existing Trademarks`.
3. New beta search: [Trade Mark Public Search Beta](https://tmrsearch.ipindia.gov.in/ESEARCH) requires OTP login.
4. Old search: [Trade Mark Public Search](https://tmrsearch.ipindia.gov.in/tmrpublicsearch/frmmain.aspx) is captcha-gated.
5. Search word mark `OmInsights`, then `OM INSIGHTS`, in at least Class 42 and Class 9.
6. Save screenshots/PDF of exact-match and similar-match results before filing.

## Source Notes

- `ominsights.in` WHOIS on 2026-05-06 returned: domain available for registration.
- `ominsights.com` WHOIS on 2026-05-06 returned: registered through GoDaddy, expiry 2027-11-06.
- Namecheap shows `.in` first-year registration at USD 9.98 and renewal at USD 11.98 as of the page checked on 2026-05-06.
- Porkbun shows `.in` registration, renewal, and transfer at USD 7.83 as of the page checked on 2026-05-06.
- Vercel domain check showed `getominsights.com` and `om-insights.com` available at USD 11.25/year; `ominsights.ai` available at USD 160 for 2 years.
