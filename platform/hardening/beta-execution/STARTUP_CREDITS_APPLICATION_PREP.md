# OmInsights Startup Credits Application Prep

Status: Prepared, applications not submitted
Last updated: 2026-05-06
Scope: Startup credits, free tiers, and non-dilutive funding readiness

This document prepares the credit-program applications OmInsights should pursue
after domain, email, website, AWS/Atlas accounts, and product story are credible.
It also records which free tiers or funding paths should be used now, delayed,
or skipped so OmInsights does not accidentally start expiry clocks too early.

## Executive Recommendation

Highest ROI credit and funding paths for OmInsights beta:

1. AWS Activate Founders.
2. MongoDB for Startups.
3. Cloudflare for Startups only if/when OmInsights needs Cloudflare Workers,
   WAF, Zero Trust, R2, or Cloudflare edge services beyond the current
   GitHub Pages/AWS path.
4. Sentry for Startups only after scrubbed error tracking is already useful.
5. Startup India DPIIT and Udyam after incorporation/company details are stable.

Do not apply while the company still looks like a placeholder project. For both
programs, a working domain, branded email, company website, clear product story,
and founder LinkedIn/company presence matter more than founders usually think.

Founder judgment: a free tier is not free if it creates a paid auto-renewal,
forces a card before OmInsights is ready, moves data outside the intended trust
posture, or starts a 90-day/12-month credit clock before beta usage exists.

## Current Priority Matrix

| Program/tool | Current action | Why |
| --- | --- | --- |
| AWS Activate Founders | Prepare now, apply after AWS account/credit-hygiene gate is clean | Directly matches AWS-first/ap-south-1 infra and Bedrock experiments. |
| AWS Activate Portfolio | Pursue only if a real Activate Provider relationship exists | Up to USD 100,000 is meaningful, but chasing fake/weak provider routes wastes time. |
| MongoDB for Startups | Prepare now, apply after Atlas/company profile is credible | Atlas is core app metadata infrastructure; existing Atlas users can apply. |
| Startup India DPIIT | Prepare now, apply after incorporation | India-specific credibility and eligibility for benefits, but recognition alone does not grant every benefit automatically. |
| Udyam/MSME | Prepare now, register after entity/GST/PAN path is ready | Official portal is free; useful as formal MSME identity after company details stabilize. |
| Startup India Seed Fund Scheme | Track after DPIIT and incubator shortlist | Useful non-dilutive path, but needs DPIIT recognition, product/market-fit story, and incubator selection. |
| Microsoft/Azure startup credits | Delay unless Azure/OpenAI-on-Azure becomes a real build path | The open offer starts a short credit clock and is not aligned with AWS-first infra. |
| GitHub for Startups | Delay until partner/funding eligibility exists | Current official program requires partner affiliation/funding and can auto-transition to paid Enterprise billing. |
| Cloudflare for Startups | Delay until Cloudflare is actually in the architecture | Strong credits, but requires payment method and expires within one year; avoid tool sprawl. |
| Vercel for Startups | Delay | Partner-backed/team path; OmInsights is AWS-first and GitHub Pages is enough for the trust site. |
| Sentry for Startups | Delay until Sentry is already safely wired | Worth considering later; do not send privileged legal text or prompts. |
| PostHog Free | Use later only for sanitized product events | Excellent free tier, but US/EU cloud only in pricing page; avoid legal matter text and disable replay by default. |
| Stripe Atlas/Mercury/Brex/Ramp | Skip for India-first beta | US-first path creates entity/banking/GST distraction before Indian paid beta is solved. |

## AWS Activate Founders

### Credit Hygiene Gate

Do this before completing AWS OTP/payment or running paid AWS workloads:

- Refresh the official AWS Activate Founders and Portfolio requirements.
- Check whether any India/APJ startup-credit promotions, AWS startup events,
  bank/accelerator/community Activate Provider routes, or generative-AI credit
  offers are currently available.
- Decide whether OmInsights should apply immediately for Activate Founders or
  wait briefly for a realistic Activate Provider path with a larger package.
- Keep the AWS root email as `aws-root@ominsights.in` and keep the Activate
  profile/application email on the `ominsights.in` domain.
- Prepare the founder request for the highest realistic AWS credit package, not
  only the smallest default package.
- Do not run paid AWS workloads before credits are approved and visible in the
  billing console.

Current execution note: AWS signup was started with `aws-root@ominsights.in` and
account name `OmInsights`, then paused at the AWS email verification OTP. Finish
that OTP/payment step only after this credit hygiene gate is reviewed.

### Current Official Findings

AWS currently describes:

- Activate Founders: USD 1,000 AWS credits for eligible self-funded startups.
- Activate Portfolio: up to USD 100,000 AWS credits for startups associated
  with an Activate Provider and holding that provider's Organization ID.
- Both packages require startups to be founded in the past 10 years, pre-Series
  B/self-funded as applicable, and have a fully functioning company website.
- AWS says Activate credits can be used for eligible AWS services and third-party
  foundation models in Amazon Bedrock.
- AWS says application processing is usually 7-10 business days.
- AWS specifically recommends a business email matching the startup domain for
  the Activate profile and credit application.

Founder action before applying: ask any real founder network, bank/startup
community, accelerator, incubator, or VC contact whether they are an AWS
Activate Provider and can provide an Organization ID. If no credible path exists
quickly, use Founders rather than waiting months.

### Apply Timing

Apply after:

- `ominsights.in` is purchased.
- `founder@ominsights.in` works and public aliases are configured.
- Website/trust pages are live.
- AWS account is created under the right root email and has budgets/MFA.
- Product description is specific and credible.
- Founder LinkedIn/profile is consistent with OmInsights.

Delay if:

- Website is not live.
- Root AWS account is under personal Gmail and migration is not planned.
- Product copy still sounds like generic AI tooling.
- You expect to join an Activate Provider soon and a larger Portfolio path is
  realistically available.

### Recommended Package

Current default: Apply for AWS Activate Founders when ready.

Do not wait months chasing a possible provider Org ID unless an accelerator,
VC, bank, or startup community relationship is real and likely to unlock a
larger package quickly.

### Application Copy

#### Company Description

OmInsights is an India-first AI-powered professional intelligence platform for
document-heavy service businesses. The first vertical is Indian litigation:
source-linked matter readiness for solo advocates and small chambers that need
to prepare hearings, track matter context, connect uploaded PDFs, and verify
AI-assisted outputs against source material.

#### Product Description

OmInsights combines a frontend web app, backend business APIs, document upload
and processing, parsing/chunking/embeddings, search/RAG, MongoDB Atlas metadata,
AWS storage/compute, and a Context Engine/MCP execution layer. The product helps
lawyers understand whether a matter is ready, what changed, which documents
support the answer, and what still requires professional verification.

#### Target Market

Initial customers are Indian litigation lawyers, solo advocates, 2-5 lawyer
chambers, and document-heavy professional service teams. Expansion may later
include chartered accountants, consultants, Middle East/Southeast Asia legal
teams, and US/EU professional service firms.

#### Why AWS

OmInsights is AWS-first because India beta users need low-latency and credible
infrastructure in ap-south-1/Mumbai. Expected AWS usage includes S3 for
documents, Lambda/ECS/Fargate for APIs/workers, SQS for async processing,
CloudFront/API Gateway for delivery, CloudWatch for logs/alarms, Secrets
Manager/SSM for secrets, and potentially Bedrock for AWS-native AI inference.

#### Funding Stage

Use the truth at application time. If self-funded/pre-revenue, say so. Do not
inflate traction, funding, or customer claims.

### AWS Credits Use Plan

Use credits for:

- ap-south-1 app hosting and worker compute.
- S3 document storage/lifecycle testing.
- SQS/Lambda/ECS/Fargate beta workloads.
- CloudWatch baseline monitoring and logs.
- Bedrock experiments only after cost guardrails are in place.

Do not use credits as permission to:

- Run oversized always-on clusters.
- Turn on unlimited logs.
- Skip budgets.
- Build multi-region before product proof.
- Leave Bedrock/AI inference without per-action cost tracking.

## MongoDB For Startups

### Current Official Findings

MongoDB currently describes MongoDB for Startups as offering Atlas credits,
Voyage AI tokens, technical expertise, and support. Their FAQ says base-tier
eligibility looks for startups that are:

- Less than 7 years old and Series A or earlier.
- Focused on a single scalable software product or service.
- Not development shops or agencies.
- Not previously accepted into MongoDB for Startups.
- Established online with an active company website and LinkedIn profile.

MongoDB says both new and existing Atlas users can apply. The page also says a
promo code can be activated later, and once activated the startup has 12 months
to use Atlas credits.

Founder action before applying: make sure the company/founder LinkedIn story,
website, and Atlas org ownership all say the same thing. The application should
read as an India-first legal-tech SaaS with source-linked matter readiness, not
as a generic AI wrapper.

### Apply Timing

Apply after:

- `ominsights.in` website is live.
- Branded email works.
- Atlas organization/project exists.
- Founder/company LinkedIn proof is consistent.
- Product story is stable.
- Initial Atlas usage pattern is clear.

Delay if:

- Atlas org is still owned by personal Gmail.
- Website says generic AI instead of source-linked matter readiness.
- You have not decided whether real lawyer data requires a paid backup-capable
  cluster.

### Application Copy

#### Company

OmInsights.

#### Product

Source-linked matter readiness software for Indian litigation teams, expanding
later to other document-heavy professional service businesses.

#### Why MongoDB

OmInsights uses MongoDB Atlas for application metadata, business/workspace
records, matter metadata, document metadata, provider snapshots with retention
controls, readiness state, and workflow read models. Large document files and
artifacts stay in AWS S3; Atlas is the metadata and app-state layer.

#### Product Category

SaaS / AI productivity / legal-tech software.

#### Product Differentiation

OmInsights does not sell a generic legal chatbot. It focuses on professional
readiness: matter state, source-linked answers, uploaded document evidence,
readiness packets, AI verification language, and clear "cannot determine" states
when sources are incomplete.

### MongoDB Credits Use Plan

Use credits for:

- MongoDB Atlas cluster tier appropriate for beta.
- Backups/restore drills for real lawyer data.
- Index and query monitoring.
- Developer support if credits make it worthwhile.

Do not use credits for:

- Storing large PDFs/blobs in Atlas.
- Keeping raw provider snapshots forever.
- Oversized clusters before P95 latency or usage proves need.
- Support plan upgrades before there is a clear operational need.

## Shared Application Checklist

- [ ] Company domain works.
- [ ] Company email works.
- [ ] Website is live.
- [ ] Founder LinkedIn is credible and mentions OmInsights.
- [ ] Product one-liner is consistent across website, LinkedIn, AWS, MongoDB,
      GitHub, and startup applications.
- [ ] Screenshots/demo evidence are available if requested.
- [ ] AWS account and Atlas org ownership use founder-controlled branded email.
- [ ] Zoho email data-center issue is resolved or consciously accepted before
      using Zoho as the long-term paid-beta identity provider.
- [ ] Costs are already budgeted/monitored before credits arrive.
- [ ] No false claims about customers, funding, or incorporation status.

## Free Tier And Credit Clock Guardrails

- Do not enter a payment method just to claim a free tier unless the service is
  already in the MVP architecture and billing caps are understood.
- Do not activate credits with 90-day or 12-month expiry before the product has
  enough beta usage to consume them meaningfully.
- Do not add a tool because credits are available. Add it because it closes a
  specific beta risk: hosting cost, database backup/latency, error triage,
  product analytics, or security posture.
- Do not route legal matter text, prompts, uploaded documents, source snippets,
  readiness packet content, or privileged support context into SaaS analytics
  or error tools.
- Prefer free plans that require no card and have hard free-tier caps during
  pre-beta.
- Any service with automatic billing transition needs a named owner, billing
  alert, and cancellation/removal date.

## India-Specific Funding Notes

- DPIIT recognition is worth preparing after incorporation, but the official
  April 2026 Startup India playbook says recognition makes a startup eligible to
  apply for benefits; it does not automatically grant every incentive.
- Udyam/MSME registration should use only the official government portal and is
  free. Do not pay private Udyam intermediaries.
- Startup India Seed Fund Scheme is a later opportunity, not a current browser
  task. Official guidelines say eligible startups need DPIIT recognition, must
  generally be incorporated not more than 2 years ago at application time, and
  receive assistance through selected incubators.
- Keep India promoter shareholding and Indian contracting posture clean if
  government schemes become important.
- Build a short incubator/community shortlist after the CA/lawyer packet and
  code-side beta gates, not before.

## Founder Dependencies

- Approve exact public startup one-liner.
- Confirm funding stage at application date.
- Confirm whether any AWS Activate Provider affiliation exists.
- Confirm whether company/founder LinkedIn should be updated before applying.
- Confirm whether to wait for incorporation before applying.
- Decide whether to request Zoho data-center migration to India or recreate the
  Zoho org in an India data center before paid/real-data beta.

## Official References

- AWS Activate credits:
  <https://aws.amazon.com/startups/lp/aws-activate-credits?lang=en-US>
- AWS Activate application guide:
  <https://aws.amazon.com/startups/learn/applying-for-aws-activate-credits-a-step-by-step-guide?lang=en-US>
- MongoDB for Startups:
  <https://www.mongodb.com/solutions/startups>
- GitHub for Startups:
  <https://github.com/enterprise/startups>
- Microsoft for Startups:
  <https://learn.microsoft.com/en-us/startups/microsoft-for-startups/overview>
- Azure startup credit offer:
  <https://learn.microsoft.com/en-us/azure/signups/overview>
- Cloudflare for Startups:
  <https://www.cloudflare.com/forstartups/>
- Vercel for Startups:
  <https://vercel.com/startups/credits>
- Sentry startup discount:
  <https://sentry.zendesk.com/hc/en-us/articles/25290106838811-Do-you-offer-a-discount-to-Startups>
- PostHog pricing/free tier:
  <https://posthog.com/pricing>
- Zoho data-center migration:
  <https://help.zoho.com/portal/en/kb/accounts/manage-your-zoho-account/articles/dc-migration>
- Zoho data-center locations:
  <https://www.zoho.com/know-your-datacenter.html>
- Startup India DPIIT benefits playbook, April 2026:
  <https://www.startupindia.gov.in/content/dam/invest-india/HomePage/Startup-Playbook-Exclusive-Benefits-for-DPIIT-Recognised-Startups-in-India-April-2026.pdf>
- Startup India Seed Fund Scheme guidelines:
  <https://www.startupindia.gov.in/content/dam/invest-india/Templates/public/Guidelines%20for%20Startup%20India%20Seed%20Fund%20Scheme.pdf>
- Udyam official portal:
  <https://www.udyamregistration.gov.in/default.aspx>
