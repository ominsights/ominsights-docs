# OmInsights Beta Operations Templates

Status: Prepared
Last updated: 2026-05-07
Scope: Manual beta operations trackers for controlled India Legal beta

These templates can be copied into a spreadsheet, Notion database, or kept as
Markdown during the first controlled beta. Do not store privileged matter text,
uploaded document contents, passwords, OTPs, API keys, or payment card details
in these trackers.

## Recommendation

For the first 5-10 lawyer beta users, use one simple spreadsheet or Notion
database owned by the founder.

Use these trackers:

- Beta user register.
- Pilot matter register.
- Support request register.
- Incident log.
- Deletion/export request tracker.
- Payment/pilot conversion tracker.
- Cost observation tracker.

Founder judgment: if the tracker is too annoying to update manually, the beta is
too broad for the current team.

## Zoho Support Labels

Create these labels in the OmInsights Zoho support mailbox. Gmail should stay a
bootstrap/recovery inbox only, not the operating mailbox for OmInsights beta
support.

- `Beta/Pilot Lead`
- `Beta/Active`
- `Beta/Needs Reply`
- `Beta/Bug`
- `Beta/Data Request`
- `Beta/Delete Export`
- `Beta/Billing`
- `Beta/Incident`
- `Beta/Converted`
- `Beta/Paused`

Routing rule:

- `support@ominsights.in` -> founder mailbox.
- `privacy@ominsights.in` -> founder mailbox + privacy label.
- `security@ominsights.in` -> founder mailbox + incident/security label.
- `grievance@ominsights.in` -> founder mailbox + grievance/privacy label.
- `billing@ominsights.in` -> founder mailbox + billing label.

## Beta User Register

| Field | Purpose |
| --- | --- |
| User ID | Internal ID, not phone/email as primary key |
| Name | Lawyer/user name |
| Firm/Chamber | Organization |
| Role | Solo advocate, partner, junior, clerk/admin, etc. |
| City/State | India market context |
| Email | Branded/contact email |
| Phone | Optional, if consented |
| Source | Referral, friend, cold outreach, etc. |
| Beta Type | Demo data, real data, paid pilot |
| Start Date | Access start |
| Review Date | Conversion or continuation review date |
| Data Sensitivity | Demo, real matter metadata, uploaded PDFs, etc. |
| Consent Accepted | Yes/No/date/version |
| Terms Version | Policy version accepted |
| Support Owner | Founder/team owner |
| Status | Invited, active, paused, converted, churned |
| Conversion Signal | Strong/medium/weak/none |
| Notes | Operational notes only, no privileged content |

## Pilot Matter Register

| Field | Purpose |
| --- | --- |
| Matter ID | Internal matter ID |
| User ID | Link to beta user |
| Matter Type | Civil, criminal, commercial, family, etc. |
| Data Source | Manual, CNR/provider metadata, uploaded documents |
| Live Matter Data? | Yes/No |
| Uploaded PDFs? | Yes/No |
| Readiness Packet Tested? | Yes/No |
| Source Links Verified? | Yes/No |
| Cannot-Determine Events | Count |
| Next Hearing Date Present? | Yes/No |
| User Feedback | Short non-privileged summary |
| Status | Active, archived, deleted, test only |

## Support Request Register

| Field | Purpose |
| --- | --- |
| Request ID | Internal support ID |
| Date Opened | Request timestamp |
| User ID | Link to beta user |
| Channel | Email, call, WhatsApp, in-app, etc. |
| Type | Bug, onboarding, data, billing, feature, privacy |
| Severity | P0/P1/P2/P3 |
| Summary | No privileged details |
| Owner | Responsible person |
| Response Due | Date/time |
| Status | Open, waiting, resolved, closed |
| Resolution | Short result |
| Follow-up Needed | Yes/No |

## Incident Log

Use this for real product/security/data issues, not normal feature requests.

| Field | Purpose |
| --- | --- |
| Incident ID | Internal ID |
| Date/Time Detected | Timestamp |
| Detected By | User/founder/monitoring |
| Severity | P0/P1/P2/P3 |
| Category | Security, privacy, data loss, outage, AI output, payment |
| Affected Users | Count or IDs |
| Affected Matters | Count or IDs, no matter text |
| What Happened | Factual short summary |
| Immediate Containment | What was done first |
| User Communication Needed | Yes/No |
| External Notice Needed | Lawyer/CA assessment |
| Root Cause | After analysis |
| Fix | What changed |
| Preventive Action | Follow-up |
| Closed Date | Timestamp |

## Deletion/Export Request Tracker

| Field | Purpose |
| --- | --- |
| Request ID | Internal ID |
| User ID | Link to beta user |
| Request Type | Export, correction, deletion, access, support copy |
| Date Received | Timestamp |
| Channel | Email/in-app/call |
| Identity Verified | Yes/No |
| Scope | Account, workspace, matter, document, payment record |
| Legal Hold/Retention Issue | Yes/No/needs lawyer review |
| Export Format | ZIP, CSV, PDF, JSON, manual packet |
| Deadline | Internal response deadline |
| Completed Date | Timestamp |
| Evidence Saved | Yes/No |
| Notes | No privileged content |

## Payment/Pilot Conversion Tracker

| Field | Purpose |
| --- | --- |
| User ID | Link to beta user |
| Beta Start | Date |
| Review Date | Date |
| Plan Offered | Founding beta, paid pilot, custom |
| Price Offered | INR |
| Billing Cycle | Monthly/quarterly/custom |
| Payment Required By | Date |
| Razorpay Invoice/Payment ID | Provider ID only |
| GST Invoice ID | Internal invoice ID |
| Status | Free beta, offered, paid, declined, paused |
| Conversion Reason | Short reason |
| Churn Risk | Low/medium/high |

## Cost Observation Tracker

| Field | Purpose |
| --- | --- |
| Date | Observation date |
| User ID | Optional |
| Matter ID | Optional |
| Action | Upload, query, import, packet, provider refresh |
| Documents | Count |
| Pages | Count |
| Input Tokens | Count if available |
| Output Tokens | Count if available |
| AI Provider | OpenAI/Anthropic/Bedrock/etc. |
| Estimated AI Cost | INR/USD |
| AWS Cost Signal | S3/Lambda/ECS/SQS/CloudWatch etc. |
| Atlas Cost Signal | Cluster/read/write/index/backups |
| Notes | No sensitive text |

## P0 Manual Operating Rules

- No beta user without a register entry.
- No real matter data without accepted beta terms/consent version recorded.
- No paid pilot without payment/invoice tracker entry.
- No deletion/export request handled only in memory.
- No incident closed without root cause and preventive action.
- No AI cost investigation using privileged document text in the tracker.

## Founder Dependencies

- Decide tracker location: spreadsheet, Notion, or local CSV/Markdown.
- Approve who can access the tracker.
- Approve retention period for beta operations records.
- Approve whether WhatsApp will be used for support; if yes, record summaries
  in the tracker because WhatsApp alone is not an operating system.
