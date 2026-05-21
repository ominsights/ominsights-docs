# OmInsights Company Beta Docs

Status: Consolidated agent entrypoint
Last updated: 2026-05-06
Owner: Founder with Codex support

Start here before touching OmInsights beta setup.

This folder contains many detailed runbooks from the browser/home execution
session. Future agents should not start by reading every file. Use the two
consolidated docs first, then open detailed runbooks only for the provider or
workstream you are actively changing.

## Read First

1. [Current State And Signoff](./BETA_EXECUTION_CURRENT_STATE_SIGNOFF.md)
2. [Real Beta Remaining Gates](./BETA_REAL_BETA_REMAINING_GATES.md)
3. [CA, Lawyer, And Coordination Packet](../legal-admin/CA_LAWYER_REVIEW_AND_COORDINATION_PACKET.md)

## Current Founder Strategy

- India-first MVP, not US-first SaaS default.
- `ominsights.in` is the only purchased domain for now.
- Zoho Mail Free is the active branded email path for safe demo continuity, but
  Zoho data-center/timezone posture must be resolved before real-data or paid
  beta.
- GitHub Pages is the active zero-cost trust-site hosting path.
- AWS remains the target production cloud in `ap-south-1`, but account
  activation is paused before OTP/payment for AWS Activate credit hygiene.
- MongoDB Atlas free Mumbai cluster is safe for demo data only.
- Razorpay test keys exist for test integration only; live/KYC is blocked until
  Indian mobile OTP, entity, current account, GST/invoice, and CA/lawyer review.
- Next sequence: prepare CA/lawyer review packet first, then run code-side real
  beta gates, then refresh AWS Activate and MongoDB startup-credit applications.
- Startup credits posture: AWS Activate and MongoDB for Startups are the only
  immediate high-ROI credit paths. Delay Cloudflare, Vercel, Sentry, Azure,
  GitHub Enterprise, and other credits unless they map to a concrete beta need
  or partner route.
- The CA/lawyer review and coordination packet is ready to use after the
  founder confirms recipients.
- Local demos can run in parallel with safe/demo data only.
- Do not store passwords, OTPs, recovery codes, API keys, DB credentials, card
  details, bank details, or KYC documents in this repo or chat.

## Detailed References

- [Execution progress tracker](./BETA_EXECUTION_PROGRESS.md)
- [Founder dependencies tracker](./FOUNDER_DEPENDENCIES.md)
- [CA, lawyer, and coordination packet](../legal-admin/CA_LAWYER_REVIEW_AND_COORDINATION_PACKET.md)
- [Post-domain closeout checklist](../domain-email/POST_DOMAIN_PURCHASE_CLOSEOUT_CHECKLIST.md)
- [AWS account runbook](../infrastructure/AWS_ACCOUNT_BROWSER_RUNBOOK.md)
- [MongoDB Atlas runbook](../infrastructure/MONGODB_ATLAS_BROWSER_RUNBOOK.md)
- [Razorpay test/live runbook](../payments/RAZORPAY_TEST_MODE_AND_LIVE_READINESS_RUNBOOK.md)
- [GitHub security runbook](../infrastructure/GITHUB_ORG_SECURITY_RUNBOOK.md)
- [Infra cost and security guardrails](../infrastructure/INFRA_COST_AND_SECURITY_GUARDRAILS.md)
- [Beta operations templates](./BETA_OPERATIONS_TEMPLATES.md)
- [Beta pilot agreement template](./BETA_PILOT_AGREEMENT_TEMPLATE.md)
- [Manual GST invoice template](../payments/MANUAL_GST_INVOICE_TEMPLATE.md)
- [Startup credits prep](../go-to-market/STARTUP_CREDITS_APPLICATION_PREP.md)
- [MVP ops stack recommendation](../go-to-market/MVP_OPS_STACK_RECOMMENDATION.md)
- [Zoho Mail Free browser runbook](../domain-email/ZOHO_MAIL_FREE_BROWSER_RUNBOOK.md)
- [Startup India DPIIT and Udyam prep](../legal-admin/STARTUP_INDIA_DPIIT_AND_UDYAM_PREP.md)
- Trust site source now lives in the external GitHub Pages website repo, not in
  this docs tree.
- Website draft content was consolidated into the deployed trust site and the
  closeout/progress notes in this folder.

## Agent Rules

- Browser-visible verification beats stale notes.
- Stop at password, OTP, CAPTCHA, recovery-code, card, bank, KYC, payment,
  subscription, or live activation boundaries.
- Keep real lawyer data out of demo/free infrastructure until P0 real-data gates
  are closed.
- If a durable rule belongs in `.ai-playbooks/`, propose it separately and wait
  for founder approval.
