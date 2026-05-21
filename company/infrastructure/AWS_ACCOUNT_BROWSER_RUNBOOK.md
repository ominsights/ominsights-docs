# OmInsights AWS Account Browser Runbook

Status: Prepared, not yet executed
Last updated: 2026-05-06
Scope: AWS-first India MVP account setup for `ap-south-1`

This runbook prepares AWS account creation and first hardening. It does not
create the account or enter payment details. Account creation, root email,
payment method, tax details, and MFA recovery all require founder approval.

## Lean-Scalable Recommendation

Use an AWS Organization from the beginning, but keep the account count tiny.

Recommended MVP structure:

- Management account: billing, organization, identity, budgets.
- Workloads account: beta application resources.
- Optional later: security/log archive account after beta usage proves the
  need.

If this feels heavy for day one, create the first AWS account as a future
management account and avoid deploying app workloads into it long term.

## Region Strategy

- Primary region: `ap-south-1` Mumbai.
- Use global services only where unavoidable: IAM, Route 53, CloudFront, AWS
  Organizations, account/billing.
- Avoid multi-region until customer demand or uptime requirements justify it.
- Keep data residency posture simple for India beta: S3, logs, queues, ECS or
  Lambda, and app metadata should default to Mumbai where practical.

## Founder Decision Needed Before Browser Execution

AWS root email options after Zoho Mail is live:

1. `aws-root@ominsights.in`
2. `cloud-admin@ominsights.in`
3. `admin@ominsights.in`

Recommendation: `aws-root@ominsights.in` as an alias routed to the founder
mailbox, not a shared human support address. It makes ownership explicit and
keeps root-account messages separate from support/billing/customer mail.

Do not create the production AWS account with a personal Gmail unless there is
a temporary emergency. If a bootstrap personal email is used, plan a root email
change after branded email is live.

## Browser Setup Steps

1. Use founder-approved root email.
2. Create AWS account.
3. Set account name: `OmInsights`.
4. Use India business/tax details only after CA confirms entity/GST posture.
5. Add payment method controlled by founder/company.
6. Enable root MFA immediately.
7. Add alternate contacts:
   - Billing: `billing@ominsights.in`
   - Operations: `support@ominsights.in` or `cloud-admin@ominsights.in`
   - Security: `security@ominsights.in`
8. Create AWS Organization with all features enabled.
9. Enable IAM Identity Center.
10. Create named admin user through Identity Center; do not use root for daily
    work.
11. Create initial monthly AWS Budget.
12. Create billing alerts.
13. Set default region in local docs/tooling to `ap-south-1`.
14. Disable root access keys if any exist; do not create root access keys.

## Budget Defaults For Pre-Beta

Create these immediately:

- Monthly total budget: USD 25 hard-warning budget.
- Alerts at 50%, 80%, 100%, and forecasted 100%.
- Separate AI/Bedrock budget later if Bedrock is used.
- Separate CloudWatch/log budget once traffic starts.
- Tagging rule for all created resources:
  - `Project=OmInsights`
  - `Environment=beta`
  - `Owner=founder`
  - `CostCenter=ominsights-beta`

Do not let startup credits hide unit-cost mistakes. Track pre-credit cost too.

## First AWS Services To Permit

MVP-friendly:

- S3 for uploads and processed document artifacts.
- CloudFront for static website/app delivery if AWS hosting is chosen.
- API Gateway only if already aligned with the backend deployment path.
- Lambda for small event-driven flows.
- ECS/Fargate only where containerized service runtime is already needed.
- SQS for document-processing flow control.
- CloudWatch with strict log retention.
- Secrets Manager or SSM Parameter Store for secrets/config.

Avoid initially:

- Kubernetes/EKS.
- Enterprise Support unless there is production revenue or real uptime need.
- Multi-region replication.
- NAT Gateway-heavy designs unless required; it can quietly dominate cost.
- Always-on oversized databases or container services.
- Expensive observability before basic CloudWatch dashboards and alerts.

## Minimum Security Controls

- [ ] Root MFA enabled.
- [ ] No root access keys.
- [ ] Alternate billing/operations/security contacts set.
- [ ] IAM Identity Center enabled.
- [ ] Daily work uses named admin/role, not root.
- [ ] Budgets and billing alerts enabled.
- [ ] CloudTrail decision documented before real beta.
- [ ] Secrets stored in Secrets Manager or SSM, not repo/env dumps.
- [ ] S3 buckets block public access by default.
- [ ] CloudWatch log retention set deliberately.
- [ ] Resource tags used from first deploy.

## AWS Activate Timing

Do not apply too early.

Apply for AWS Activate Founders after:

- Domain is purchased.
- Website is live.
- Company email works.
- AWS account exists and is secured.
- Product story and pilot plan are credible.

Official AWS Activate page currently describes Activate Founders as USD 1,000
credits for eligible startups, with requirements including a functioning
company website and being founded in the past 10 years, self-funded or
pre-Series B, not associated with an Activate Provider, and new to Activate
credits.

## Official References

- AWS root user MFA:
  <https://docs.aws.amazon.com/IAM/latest/UserGuide/enable-mfa-for-root.html>
- AWS root user best practices:
  <https://docs.aws.amazon.com/IAM/latest/UserGuide/root-user-best-practices.html>
- AWS alternate contacts:
  <https://docs.aws.amazon.com/accounts/latest/reference/manage-acct-update-contact-alternate.html>
- AWS Organizations:
  <https://docs.aws.amazon.com/organizations/latest/userguide/orgs_manage_org_create.html>
- AWS Budgets:
  <https://aws.amazon.com/documentation-overview/budgets/>
- AWS Activate credits:
  <https://aws.amazon.com/startups/lp/aws-activate-credits>
