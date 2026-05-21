# OmInsights Founder Dependencies

Status: Active dependency tracker
Last updated: 2026-05-06
Scope: Items Codex cannot safely complete without founder action, payment,
verification, or external professional input

This tracker exists so OmInsights setup keeps moving without hiding blockers.
Personal addresses, phone numbers, passwords, OTPs, card details, and recovery
codes must not be stored here.

For the concise future-agent view, start with:

- [Beta execution docs README](./README.md)
- [Current state and signoff](./BETA_EXECUTION_CURRENT_STATE_SIGNOFF.md)
- [Real beta remaining gates](./BETA_REAL_BETA_REMAINING_GATES.md)
- [CA, lawyer, and coordination packet](../legal-admin/CA_LAWYER_REVIEW_AND_COORDINATION_PACKET.md)

## Founder-Owned Browser Actions

- [x] Complete `ominsights.in` purchase in Porkbun.
  - Dependency reason: Zoho Mail domain verification, website publishing,
    DNS, email authentication, startup applications, and Razorpay review depend
    on domain control.
  - Current state: purchase confirmed on 2026-05-06. Receipt/order `10273411`
    records successful 1-year registration for `$7.83 USD`; domain management
    shows expiry `2027-05-06`.
  - Founder guardrail: keep receipt in finance records and keep ownership under
    a founder/company-controlled registrar account.

- [x] Enable Porkbun MFA after domain purchase.
  - Dependency reason: registrar compromise can break website, email, DNS,
    password resets, and payment trust.
  - Current state: login notification settings are enabled and founder
    confirmed Porkbun MFA is enabled.
  - Founder guardrail: save recovery codes in the founder password manager,
    not in repo docs or screenshots.

- [ ] Confirm Porkbun auto-renewal and payment method.
  - Dependency reason: losing the domain later is a company-killing avoidable
    mistake.
  - Current state: registrar UI appears to show auto-renew enabled, but founder
    should still confirm domain-level renewal settings and payment method.
  - Founder guardrail: keep billing under founder/company-controlled payment,
    not a contractor or temporary card.

- [x] Decide free-vs-paid email workspace path.
  - Dependency reason: branded email unlocks website trust, startup programs,
    GitHub/AWS/Mongo ownership, and Razorpay review. Paid email is not required
    for the first MVP trust surface.
  - Founder decision on 2026-05-06: use Zoho Mail Free now and delay Microsoft
    365 until paid beta or operational need justifies recurring cost.
  - Current state: Zoho Mail Free is live for `ominsights.in`, first mailbox is
    `founder@ominsights.in`, and no Microsoft subscription was purchased.
  - Founder guardrail: stop before any Zoho paid upgrade, card entry, annual
    commitment, add-on, or migration that creates recurring cost.

- [ ] Resolve Zoho India data-center posture before real-data or paid beta.
  - Dependency reason: provider records should match the India-first company
    posture before Razorpay live, startup programs, invoices, or paid customer
    trust flows depend on them.
  - Current state: Zoho organization profile shows `OmInsights`, Mail Free, and
    the branded super-admin email. Browser audit corrected the Zoho user/profile
    country to India and custom `user_country` to `IN`, but Zoho Accounts still
    showed the account in the United States data center and Zoho Mail Admin
    still showed timezone `America/New_York`. Zoho's official docs say
    data-center migration can be requested by emailing
    `migrations@zohoaccounts.com`; its data-center page lists Mumbai as India
    primary.
  - Founder action: request migration to India or recreate the Zoho org in the
    India data center, and set timezone to India/Asia-Kolkata, before treating
    Zoho as the long-term identity spine for real lawyer data or paid beta.
  - Browser note from 2026-05-07: official Zoho guidance points to an email
    request to `migrations@zohoaccounts.com`, not a simple self-serve data-center
    toggle. Use `founder@ominsights.in` in Zoho Mail for this request; do not
    use Gmail for OmInsights operational support.
  - Execution note: migration request was sent from `founder@ominsights.in` to
    `migrations@zohoaccounts.com` on 2026-05-07, then the official Zoho DC
    migration form was submitted from the signed-in super-admin session for
    migration from United States `US` to India `IN`.
  - Current Zoho response: Zoho says migration can take up to 48 hours, is
    usually performed between Mondays and Thursdays, needs a founder-provided
    preferred date/time, and requires avoiding Zoho account/app usage during the
    migration because changes made during the migration process will not move.
    Zoho also flagged `ZohoVoice` as unavailable in India; OmInsights does not
    intentionally use it, so it can be ignored/removed if Zoho confirms.
  - Execution note: scheduling reply was sent from `founder@ominsights.in` on
    2026-05-07, requesting Monday, May 11, 2026 at 10:00 PM IST. The reply
    confirmed destination India `IN`, accepted the app-usage freeze, confirmed
    ZohoVoice is not intentionally used, and asked Zoho for any pre-migration
    DNS, mailbox, alias, export, or admin steps.
  - Founder action: wait for Zoho schedule confirmation, keep Porkbun DNS access
    ready, and avoid making new Zoho changes during the confirmed migration
    window.
  - Founder guardrail: do not publish or enter a founder home address as the
    business address unless the CA/lawyer/founder deliberately approve that
    posture.

- [x] Approve and complete Zoho DNS record changes in Porkbun.
  - Dependency reason: wrong DNS can break email or website.
  - Current state: Zoho verification TXT, MX, SPF, DKIM, and DMARC monitoring
    were added in Porkbun. Zoho DNS Mapping verified all required records on
    2026-05-06.

- [ ] Complete founder-only Zoho/Porkbun security hardening.
  - Dependency reason: email and registrar access become recovery paths for
    AWS, MongoDB, GitHub, Razorpay, startup programs, and beta support.
  - Current state: domain/email setup is working. Founder confirmed Porkbun MFA
    and Zoho MFA are enabled. Recovery-code storage, backup/recovery routes,
    renewal payment, and periodic account safety review remain founder-private
    checks.
  - Founder guardrail: save recovery codes in the founder password manager,
    not repo docs, screenshots, or browser-visible handoffs.

- [x] Test branded email send/receive.
  - Dependency reason: do not invite beta users from an address before proving
    inbound and outbound mail actually works.
  - Current state: aliases `hello@`, `support@`, `privacy@`, `security@`,
    `billing@`, and `grievance@` are live and routed to
    `founder@ominsights.in`. On 2026-05-06, inbound tests from the OmInsights
    Gmail bootstrap account landed for `founder`, `hello`, `support`,
    `privacy`, `security`, `billing`, and `grievance`; outbound mail from
    `founder@ominsights.in` was received by Gmail.

- [x] Create private operational aliases before account creation.
  - Dependency reason: AWS root, MongoDB Atlas owner, GitHub org contact, and
    cloud-admin ownership should be stable before accounts are created.
  - Current state: created `aws-root@`, `cloud-admin@`, `mongo-admin@`,
    `github-admin@`, `legal@`, and `accounts@`, all routed into
    `founder@ominsights.in`. Sent one routing test to all six role aliases from
    the OmInsights Gmail bootstrap account; Zoho received all six messages.
  - Founder guardrail: these aliases should stay routed to a founder-controlled
    mailbox until OmInsights has a real team/process for shared access.

- [x] Approve and execute GitHub bootstrap hardening for MVP.
  - Dependency reason: `https://github.com/ominsights` already exists as a
    GitHub user account, not a GitHub organization. Core repos already point to
    `github.com/ominsights/...`, so changing this now affects all remotes,
    GitHub Pages publishing, CI/CD, future team access, and startup-credit
    posture.
  - Current state: use GitHub Free now; do not buy Team or Enterprise. The
    current account has been branded, `founder@ominsights.in` is verified and
    primary, 2FA is enabled with passkey plus authenticator app, recovery codes
    were handled founder-side only, all core product repos are private, the
    public Pages repo publishes the trust site, and Dependabot alerts/security
    updates are enabled across the core repos and website repo.
  - Completed technical work: OmInsights UI, Context Engine, and File
    Processing dependency remediations were merged through PRs. UI now reports
    zero GitHub Dependabot alerts and zero `npm audit` vulnerabilities. CE and
    File Processing remote manifests contain patched versions; GitHub may still
    show stale Dependabot counts briefly while dependency graph processing
    catches up. Post-merge recheck returned UI 0 open alerts, but still
    returned the old CE 25 / FP 5 counts.
  - Remaining founder call: schedule exact-brand organization migration later,
    either by renaming the current `ominsights` user and creating a real
    `ominsights` organization, or by creating a fallback organization such as
    `ominsights-in`.

- [x] Move GitHub account primary/contact email to Zoho.
  - Dependency reason: company credibility is stronger with
    `founder@ominsights.in` than with a bootstrap Gmail, but Gmail should remain
    as backup until branded mail recovery is proven.
  - Current state: `founder@ominsights.in` is verified and set as primary and
    notification email. Zoho MFA is founder-confirmed. Gmail can remain as
    backup recovery intentionally until OmInsights has a second trusted admin
    path. Branded email send/receive is now verified.

- [x] Publish MVP trust website on `ominsights.in`.
  - Dependency reason: Razorpay review, startup programs, beta invites, and
    Indian lawyer trust all need a credible public surface before real beta.
  - Current state: public GitHub Pages repo `ominsights.github.io` is live,
    `https://ominsights.in/` serves the trust site, the GitHub Pages domain is
    verified, the HTTPS certificate is approved, and HTTPS enforcement is
    enabled. Porkbun default parking and wildcard records were removed.
  - Founder guardrail: founder/lawyer still need to approve public copy before
    real lawyer data beta, especially pricing/beta language, no-legal-advice
    language, privacy/DPDP language, and business address posture.

- [x] Complete MongoDB Atlas founder/security setup for safe demo data.
  - Dependency reason: Codex can prepare Atlas structure, but real account
    ownership, payment, and free-vs-paid cluster posture are founder/business
    decisions.
  - Current state: Atlas was created under `mongo-admin@ominsights.in`.
    Organization `OmInsights` exists, project is `ominsights-beta`, and
    org-level MFA requirement is enabled. The free cluster exists as AWS
    Mumbai/ap-south-1, `ominsights-beta-ap-south-1`, `$0/hour`, no sample
    dataset, and no automated security setup. Two database users exist:
    `ominsights_beta_admin` for admin/control tasks and `ominsights_beta_app`
    for app runtime access. The app user is restricted to the Mumbai beta
    cluster. Network access is limited to the founder's current IP allowlist
    entry, not broad `0.0.0.0/0`.
  - Founder guardrail: the Free cluster is for safe demo data only. Real lawyer
    matter data beta still needs a backup/restore-capable posture, tighter
    database privileges, production network access, Secrets Manager/SSM wiring,
    index verification, and a restore drill.

- [ ] Upgrade MongoDB Atlas posture before real lawyer data.
  - Dependency reason: real privileged matter data needs recoverability and
    tighter operational control than a free demo cluster.
  - Required before real data beta: choose backup-capable tier or equivalent
    restore posture, complete one restore drill, tighten the app user away from
    broad read/write where practical, restrict production network access to app
    egress/private connectivity, store connection details only in secret
    storage, and verify Business Service indexes.

- [ ] Decide website hosting for the basic trust site.
  - Recommended MVP default: publish the static trust site free via GitHub
    Pages now, then move to AWS S3 + CloudFront later once the AWS account,
    budgets, ACM, and production routing are ready.
  - Dependency reason: publication path affects DNS records and future app
    routing.
  - Current state: the GitHub Pages path is executed and live at
    `https://ominsights.in/`. Keep this dependency open only for the future AWS
    migration decision.

- [ ] Approve public pricing/beta wording before publishing.
  - Recommended MVP default: "Founding beta access by invitation. Paid pilot
    pricing shared after fit confirmation." Do not publish unlimited AI or
    vague enterprise promises.
  - Dependency reason: public pricing affects Razorpay review, sales
    expectations, refund wording, and paid beta constraints.

- [ ] Approve public business address/contact posture before Razorpay live.
  - Dependency reason: Razorpay and customer trust pages typically require a
    contact page with real business contact details.
  - Current safe posture: do not publish founder home address in repo drafts.
    Use company registered office or approved business mailing address once
    available.

- [ ] Approve Razorpay timing and bootstrap ownership.
  - Dependency reason: Razorpay test mode can be prepared early, but live
    payment collection should not happen until entity, current account, GST
    stance, invoice path, policies, and webhook gates are clean.
  - Current state: signup was started with `billing@ominsights.in`, India was
    selected as the company registration country, and test keys were generated.
    Key values are founder-held only and must not be stored in repo docs or
    chat. Full onboarding is blocked until the founder has access to an Indian
    mobile number for OTP.
  - Current recommendation: use Razorpay for India-first paid beta, but avoid
    routing real OmInsights company revenue through personal accounts.
  - Founder guardrail: no live keys, payment activation, or subscription terms
    acceptance without founder approval.

- [ ] Prepare Razorpay live/KYC packet before paid beta.
  - Dependency reason: live settlement and paid beta need an Indian mobile OTP
    path, entity documents, authorized signatory proof, bank/current account,
    GST/invoice stance, and reviewed website policies.
  - Required later: Indian mobile number, legal entity name, company PAN,
    incorporation certificate, MOA/AOA, Board Resolution or Power of Attorney,
    authorized signatory PAN/address proof, UBO details where applicable,
    company current account proof, GSTIN or CA-approved stance, SAC/GST review,
    and final public policy pages.

- [ ] Confirm entity type, exact legal name, and DPIIT/Udyam timing.
  - Dependency reason: DPIIT recognition and Udyam registration depend on the
    actual Indian entity record, PAN, registered-office posture, authorized
    signatory, DSC, and CA/CS filing advice.
  - Current recommendation: prepare materials now, apply after incorporation
    details are stable and product/website evidence is credible.

- [ ] Approve startup-credit application timing and public one-liner.
  - Dependency reason: AWS Activate and MongoDB for Startups applications should
    match the public website, company email, founder profile, funding status,
    and cloud account ownership.
  - Current recommendation: prepare now, apply after the outside credibility
    surface is strong enough to avoid avoidable rejection.
  - AWS hygiene gate: AWS signup is intentionally paused at the email OTP sent
    to `aws-root@ominsights.in`. Before the founder completes AWS OTP/payment,
    Codex should refresh the AWS Activate application packet, check current AWS
    Activate Founders/Portfolio requirements, and look for any India/APJ startup
    credit paths or Activate Provider routes that could increase the credit
    amount. Do not finish AWS payment/account activation first and then think
    about credits later.
  - Updated credit posture: highest ROI first is AWS Activate plus MongoDB for
    Startups; Cloudflare, Vercel, Sentry, GitHub Enterprise, Azure, and other
    startup credits should wait unless they are already tied to a concrete
    beta need or partner path. Prefer no-card free tiers until the product is
    ready to use the credits before expiry.

- [ ] Approve beta ops tracker location and analytics/privacy posture.
  - Dependency reason: beta user registers, analytics, session replay, and error
    tracking can accidentally collect sensitive legal workflow context if not
    scoped.
  - Current recommendation: start with GitHub/local docs/spreadsheet/Notion for
    ops, add PostHog only for product events, disable session replay on legal
    matter pages by default, and use Sentry only for scrubbed technical errors.

- [ ] Choose beta tracker owner, storage location, and access list.
  - Dependency reason: beta operations records contain customer/contact/support
    metadata and need controlled access.
  - Current recommendation: one founder-owned spreadsheet or Notion database for
    the first 5-10 lawyer pilots, with no privileged matter text stored inside.

- [ ] Approve infra budget thresholds and data retention posture.
  - Dependency reason: budget alerts, CloudWatch retention, S3 lifecycle, raw
    provider snapshot TTL, and Atlas backup tier all affect cost, trust, and
    recoverability.
  - Current recommendation: start with strict low budgets, 30-day beta app log
    retention, short TTL for temp/provider snapshots, and backup-capable Atlas
    posture before real lawyer data.

- [ ] Get CA approval on manual invoice template before paid beta.
  - Dependency reason: invoice series, SAC/accounting code, GST rate,
    place-of-supply, CGST/SGST vs IGST, free beta grants, and filing cadence
    need professional confirmation.

- [ ] Get lawyer approval on beta pilot agreement before real data beta.
  - Dependency reason: real lawyer matter data needs clear no-legal-advice,
    confidentiality, DPDP/privacy, no-training, deletion/export, liability, and
    incident-support terms.

## External Professional Dependencies

- [ ] CA/CS: entity incorporation path and timing.
  - Needed before: company current account, clean GST, Razorpay live,
    contracts under company name, reliable invoices.
  - Coordination packet:
    [CA_LAWYER_REVIEW_AND_COORDINATION_PACKET.md](../legal-admin/CA_LAWYER_REVIEW_AND_COORDINATION_PACKET.md).

- [ ] CA: GST/SAC/invoicing review.
  - Needed before: paid beta, Razorpay live invoices, GST-compliant invoice
    wording, place-of-supply handling.

- [ ] Lawyer: website policies and beta/pilot agreement review.
  - Needed before: real lawyer data beta.
  - Focus areas: DPDP posture, no-legal-advice disclaimer, AI verification
    wording, limitation of liability, confidentiality, deletion/export,
    incident notices, and court/legal-data use posture.
  - Coordination packet:
    [CA_LAWYER_REVIEW_AND_COORDINATION_PACKET.md](../legal-admin/CA_LAWYER_REVIEW_AND_COORDINATION_PACKET.md).

- [ ] IP/trademark professional: official trademark search and filing.
  - Needed before: broad public launch or heavy brand spend.
  - Current state: public search portals identified; official search remains
    CAPTCHA/OTP-gated.

- [ ] Bank/Razorpay: current account and live payment activation.
  - Needed before: paid beta.
  - Founder guardrail: do not route real revenue through personal accounts.

## Codex-Owned Drafting Work Completed

- [x] Website/trust page drafts.
- [x] Beta terms and pilot agreement template.
- [x] No-legal-advice and AI verification snippets.
- [x] DPDP-style consent notice.
- [x] Razorpay test-mode and website-readiness checklist.
- [x] Beta register, incident log, deletion/export tracker.
- [x] AWS/MongoDB/GitHub security configuration recommendations.
- [x] Startup program application notes.
- [x] Post-domain purchase closeout checklist.
- [x] CA/lawyer/bank/IP/startup-credit coordination packet and email templates.

## No-Spend Work Codex Can Continue Without Domain Purchase

- [x] Keep using the lean scalable MVP strategy: prepare everything that lowers
  beta execution risk, but defer spend until it unlocks a real next step.
- [x] Refine website/trust drafts without publishing them.
- [x] Convert website/trust drafts into a deployable static site bundle and
  browser publishing runbook.
- [x] Refine Zoho Mail Free, DNS, and email authentication runbooks without
  activating any paid tenant.
- [x] Prepare GitHub org settings and repo security recommendations without
  requiring branded email yet.
- [x] Prepare AWS Organization/account guardrails, budget alarms, and
  ap-south-1 infra defaults without applying for credits too early.
- [x] Prepare MongoDB Atlas project/security/backup posture without creating
  live paid infrastructure early.
- [x] Prepare Razorpay test/live readiness and GST invoice path without routing
  real company revenue through personal accounts.
- [x] Prepare beta ops trackers, incident handling, deletion/export, manual
  invoice, and support workflows locally.
- [x] Continue official-source research where no payment, OTP, CAPTCHA, or
  professional filing is required.

## Public/Live Activation Chain

```text
Domain purchase
  -> registrar MFA and DNS access
  -> Zoho Mail domain verification and branded email
  -> website/trust page publishing
  -> AWS/MongoDB/GitHub/Razorpay/startup program credibility
  -> real data beta trust surface
  -> paid beta readiness after entity/GST/Razorpay
```

No-spend prep can continue before this chain starts.
