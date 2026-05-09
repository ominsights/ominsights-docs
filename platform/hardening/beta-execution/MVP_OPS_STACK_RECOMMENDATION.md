# OmInsights MVP Ops Stack Recommendation

Status: Prepared, tools not provisioned
Last updated: 2026-05-06
Scope: Minimal SaaS/operator tool stack for pre-beta to controlled beta

This document decides which SaaS tools OmInsights should use now, delay, or
skip so beta operations stay cheap, credible, and scalable without tool sprawl.

## Executive Recommendation

For beta, OmInsights should run on the smallest serious stack:

- Zoho Mail Free for company email.
- GitHub for source control and issues.
- AWS for hosting/infra.
- MongoDB Atlas for app/document metadata.
- PostHog only when beta analytics are needed and events are scrubbed.
- Sentry only when real frontend/backend error triage needs a UI and events are
  scrubbed.
- Local Markdown/Notion optional for founder ops notes.

Skip Datadog, Mixpanel, HubSpot, Intercom, paid Slack, and paid Linear until the
team or customer volume proves they reduce pain.

Founder judgment: early beta failure will come from unclear trust, bad
onboarding, weak support, AI cost leaks, or missed matter-readiness proof. It
will not be fixed by buying more SaaS tools.

## Apply Or Create Now

### Zoho Mail Free

Use now for:

- `founder@ominsights.in`.
- Live public aliases: `hello@`, `support@`, `privacy@`, `security@`,
  `billing@`, `grievance@`.
- Customer communication, invoices, support, legal/policy contact.

Why now: lawyers trust branded email more than Gmail, and domain email helps
AWS Activate, MongoDB, GitHub, Razorpay, and beta credibility.

Why Zoho now: it gives OmInsights a credible branded mailbox at zero recurring
cost. Microsoft 365 stays a good paid upgrade later, but it is not needed to
invite the first controlled beta users.

India-first correction from browser audit: the current Zoho account works, and
the user country/profile was corrected to India, but Zoho Accounts still showed
the account in the United States data center and Zoho Mail Admin still showed
timezone `America/New_York`. Zoho's official migration guidance says
organizations can request data-center migration by emailing
`migrations@zohoaccounts.com`, and Zoho's data-center page lists Mumbai as the
India primary data center. Before real-data or paid beta, either migrate this
Zoho org to India or recreate the org in the India data center, and set the
timezone to India/Asia-Kolkata. Do not ignore this just because email
send/receive works.

Do not create or publish `noreply@` until OmInsights has real transactional
email sending, unsubscribe expectations, and product ownership for automated
mail.

### GitHub

Use now for:

- Source control.
- Private repos.
- Issues/project board if needed.
- Branch protection.
- Secret scanning/Dependabot.

Recommended plan: Free or Team, not Enterprise.

Why now: already core to source control and CI/CD.

### Local Markdown Docs

Use now for:

- Hardening docs.
- Beta checklists.
- Readiness gates.
- Architecture references.

Why now: low-friction and versioned in the OmInsights workspace.

## Create When First Beta Users Exist

### PostHog

Use when:

- You need product analytics across real beta flows.
- You want to measure registration, matter creation, import success, document
  linking, readiness packet generation, and return usage.
- You need session replay for UX debugging, after privacy review.

Recommended beta usage:

- Start free.
- Track only product events, not matter text or privileged document content.
- Disable or carefully mask session replay for legal data screens unless lawyer
  review confirms the posture.
- Set billing limits before adding a card.

Official pricing page currently says PostHog Free requires no credit card,
includes 1 project, 1-year retention, unlimited team members, monthly free
volumes, and cloud-region choices of US (Virginia) or EU (Frankfurt). Use only
scrubbed/anonymous product events for India Legal beta unless counsel approves
otherwise. Session replay should be disabled by default on legal matter screens.

### Sentry

Use when:

- You need UI/backend error grouping and alerts beyond logs.
- Real beta users are hitting errors that CloudWatch/local logs make too slow
  to triage.

Recommended beta usage:

- Start Developer only if one user is enough.
- Move to Team only when more engineers need access or integrations matter.
- Scrub request bodies and user data.
- Never send privileged legal text, uploaded document content, prompts, or raw
  AI outputs into Sentry events.

Official pricing page currently shows Developer as free for one user, Team at
USD 26/month when billed annually with default prepaid data, and Business at
USD 80/month.

Sentry's official startup-discount help page says qualified startups can get
USD 5,000 in credits, with credits expiring after one year. Treat that as a
later discount on a tool already needed, not a reason to add Sentry before
CloudWatch/logs prove painful.

## Optional, But Not Required Yet

### Notion

Use if the founder wants a lightweight private operating workspace:

- Beta user register.
- Pilot notes.
- Sales/support notes.
- Weekly founder review.

Keep customer-sensitive legal matter content out of Notion unless data/privacy
posture is reviewed. Notion is convenient, but OmInsights should not scatter
privileged matter details into random SaaS tools.

Official pricing page currently shows a free plan and paid Plus/Business plans.

### Linear

Use later if GitHub Issues becomes noisy.

For now, GitHub Issues/projects are enough. Linear is excellent, but adding it
before the team has issue-management pain creates more places to maintain.

Official pricing page currently shows a free plan with limits, then paid Basic
and Business plans.

## Delay

### Slack

Delay until:

- There are at least 3-5 active collaborators, or
- You need customer/community channels, or
- Email/WhatsApp/GitHub comments become too slow.

For pre-beta, normal branded email plus GitHub comments are enough. Paid Slack
is not a product-readiness blocker.

### Vercel

Delay as the primary production host because OmInsights is AWS-first and the
trust site is already live on GitHub Pages for zero cost. Vercel's startup
credits page currently advertises up to USD 30,000 but expects a team and
partner-backed proof. For OmInsights, that is only useful if the UI deployment
path moves to Vercel for a concrete reason.

Good temporary use:

- Preview deployments.
- Internal UI review.
- Non-production prototypes.

### Cloudflare

Delay unless there is a specific DNS/CDN/WAF/Workers/R2/Zero Trust need not
already covered by Porkbun DNS plus AWS CloudFront.

Cloudflare is powerful, but adding another edge/security vendor before the
architecture requires it increases operational surface area.

Cloudflare's official startup page currently lists credit tiers from USD 5,000
for bootstrapped/stealth startups up to USD 250,000, with one-year expiry or
full credit use, a payment method requirement, and post-credit card billing.
That is attractive later, but it is not a reason to move the current domain/DNS
or trust site away from the lean setup.

## Skip For Beta

### Datadog

Skip for beta. It is powerful but too expensive and operationally heavy for this
stage. Use CloudWatch, structured logs, and focused dashboards first.

### Mixpanel

Skip unless PostHog fails a specific analytics need. PostHog has a generous
free tier and also covers product analytics, replay, feature flags, and
lightweight LLM analytics.

### HubSpot

Skip until there is a repeatable outbound/inbound sales process. A spreadsheet
or Notion table is enough for the first 5-20 lawyer pilots.

### Intercom

Skip until support volume justifies embedded chat. For legal beta, direct
founder support by branded email is better and more trusted.

## Minimal Beta Tooling Decisions

- Source control: GitHub.
- Issue tracking: GitHub Issues initially.
- Docs/checklists: ominsights-docs/local Markdown.
- Customer support: `support@ominsights.in`.
- Privacy/security/grievance: aliases routed to founder mailbox.
- Product analytics: PostHog after real beta flow exists.
- Error tracking: Sentry only after CloudWatch/logs become inefficient.
- Sales CRM: spreadsheet/Notion table.
- Customer chat: none at first; use email and founder calls.

## Startup Credit Posture

- Apply early only when the tool is already core: AWS Activate and MongoDB for
  Startups.
- Prepare but do not rush India schemes: DPIIT, Udyam, and Startup India Seed
  Fund need incorporation/entity details and credible product evidence.
- Delay platform credits that introduce a short clock, card requirement, or
  architecture distraction: Azure, Cloudflare, Vercel, GitHub Enterprise,
  Sentry startup credits.
- Keep all SaaS signups on company-branded aliases where possible, but do not
  let a non-India data center become the permanent identity spine for paid beta.

## Founder Dependencies

- Decide whether the beta user register lives in Notion, spreadsheet, or local
  Markdown/CSV.
- Approve whether PostHog can be used for product analytics during legal beta.
- Approve whether session replay is disabled by default for legal matter pages.
- Approve whether Sentry can receive scrubbed technical error events.

## Official References

- PostHog pricing:
  <https://posthog.com/pricing>
- Sentry pricing:
  <https://sentry.io/pricing/>
- Linear pricing:
  <https://linear.app/pricing>
- Notion pricing:
  <https://www.notion.com/pricing>
- Vercel pricing:
  <https://vercel.com/pricing>
- Slack plans:
  <https://slack.com/plans/compare>
- Cloudflare plans:
  <https://www.cloudflare.com/plans/>
- Cloudflare for Startups:
  <https://www.cloudflare.com/forstartups/>
- Sentry startup discount:
  <https://sentry.zendesk.com/hc/en-us/articles/25290106838811-Do-you-offer-a-discount-to-Startups>
- Zoho data-center migration:
  <https://help.zoho.com/portal/en/kb/accounts/manage-your-zoho-account/articles/dc-migration>
- Zoho data-center locations:
  <https://www.zoho.com/know-your-datacenter.html>
