# OmInsights Infra Cost And Security Guardrails

Status: Prepared, not yet applied
Last updated: 2026-05-06
Scope: AWS ap-south-1, MongoDB Atlas, logs, storage, budgets, secrets, tags

This document defines lean-scalable beta infrastructure guardrails. It is not a
CDK implementation file; it is the browser/home setup checklist and config
target for the infra repo.

## Executive Recommendation

OmInsights should start with strict cost visibility and modest production
posture, not enterprise overbuild.

Default beta principles:

- Primary AWS region: `ap-south-1`.
- Every paid service gets a budget or visible cost owner.
- No indefinite CloudWatch logs.
- No privileged legal text in logs or analytics.
- Documents/artifacts live in S3, metadata in MongoDB Atlas.
- Secrets live in AWS Secrets Manager or SSM Parameter Store, not code/docs.
- Atlas free/lowest tier is only for safe demo data; real lawyer data needs a
  restore path.
- AI cost events must be tracked per upload, query, import, packet, provider
  call, and generation.

## AWS Budget Alarms

Create these immediately after AWS account setup:

| Budget | Amount | Alerts | Purpose |
| --- | ---: | --- | --- |
| Account monthly total | USD 25 | 50%, 80%, 100%, forecasted 100% | Early account burn guard |
| AI/Bedrock monthly | USD 10 | 50%, 80%, 100% | Prevent model experiments from leaking |
| CloudWatch logs monthly | USD 5 | 80%, 100% | Catch verbose logging and retention mistakes |
| S3 monthly | USD 5 | 80%, 100% | Catch storage/lifecycle mistakes |
| Data transfer/CDN monthly | USD 5 | 80%, 100% | Catch public asset or egress surprises |

Notes:

- Budgets are delayed signals; AWS says cost data may lag. They are guardrails,
  not hard circuit breakers.
- Keep founder email on all budget alerts.
- Add SNS/chat routing later only if alert volume justifies it.
- Increase budgets deliberately after beta usage proves need.

## Required Cost Tags

Use these tags on supported AWS resources:

| Tag | Example | Purpose |
| --- | --- | --- |
| `Project` | `OmInsights` | Company/product grouping |
| `Environment` | `dev`, `staging`, `beta-prod` | Cost and access separation |
| `Service` | `business-service`, `file-processing`, `context-engine`, `web` | Service ownership |
| `Vertical` | `legal`, `platform` | Track legal beta cost |
| `CostOwner` | `founder` | Human owner |
| `DataClass` | `none`, `metadata`, `legal-docs`, `logs` | Privacy/cost policy |
| `ManagedBy` | `manual`, `cdk`, `terraform` | Drift control |

Do not invent too many tags. If a tag will not be used in billing, access, or
operations, it is noise.

## CloudWatch Log Retention

Default retention:

| Log Type | Retention | Notes |
| --- | ---: | --- |
| Dev/local-like cloud logs | 7 days | Cheap debugging only |
| Staging logs | 14 days | Enough for beta QA |
| Beta production app logs | 30 days | Default for real beta |
| Security/audit logs | 90 days | Only if scrubbed and useful |
| Raw request/response debug logs | Disabled | Never log privileged legal text |

Rules:

- No log group should be `Never Expire` unless explicitly approved.
- Logs must redact secrets, provider tokens, payment identifiers beyond safe IDs,
  document text, prompts, AI output bodies, and privileged matter content.
- Log request IDs, tenant IDs, matter IDs, action names, timings, status codes,
  token counts, and provider IDs instead of raw content.
- Review top log groups weekly during beta.

## S3 Bucket And Lifecycle Posture

Recommended bucket categories:

- `ominsights-beta-uploads`: user-uploaded documents.
- `ominsights-beta-artifacts`: processed artifacts/readiness packets.
- `ominsights-beta-temp`: temporary uploads, exports, and transient files.
- `ominsights-beta-audit`: scrubbed operational evidence if needed.

Minimum controls:

- Block public access on all buckets by default.
- Server-side encryption enabled.
- Versioning enabled for user document buckets if restore requirement needs it.
- Access logs or CloudTrail data events only where cost is justified.
- Lifecycle rules reviewed with deletion/export policy.

Suggested lifecycle:

| Data | Lifecycle |
| --- | --- |
| Incomplete multipart uploads | Abort after 7 days |
| Temporary upload/export files | Expire after 1-7 days |
| Raw provider snapshots | Expire after 7-30 days unless legal review says otherwise |
| Processed transient artifacts | Expire after 30-90 days if reproducible |
| User-uploaded matter documents | Retain per beta terms until user deletion/export/account closure |
| Deleted user data tombstones | Keep metadata only as legally needed, no document content |

Founder warning: do not add aggressive lifecycle deletion to real lawyer
documents until the beta terms and deletion/export process are clear. Lifecycle
rules apply to existing and future objects, so one wrong rule can delete useful
data.

## Secrets And Config

Use Secrets Manager for:

- MongoDB connection URI/passwords.
- Razorpay live/test secrets.
- OpenAI/Anthropic/other AI provider keys.
- Bedrock/provider credentials where applicable.
- Webhook secrets.

Use SSM Parameter Store for:

- Non-secret config.
- Feature flags if not using a feature flag service.
- Region names.
- Public app URLs.
- Retention days and limits.

Rules:

- Never store secrets in repo docs, `.env.example` with real values, screenshots,
  tickets, support emails, or browser notes.
- Rotate secrets before real data beta.
- Separate test and live payment secrets.
- Separate dev/staging/beta-prod secrets.

## MongoDB Atlas Guardrails

For safe demo data:

- Free/lowest tier is acceptable.
- Still use MFA, least-privilege users, and IP allowlists.

For real lawyer data beta:

- Use AWS Mumbai/AP_SOUTH_1 where available for chosen tier.
- Enable a backup/restore posture that can pass a restore drill.
- Avoid `0.0.0.0/0` network access.
- Separate Atlas users from database users.
- Rotate database passwords before real data beta.
- Verify indexes for tenant, workspace, matter, document, payment, and readiness
  lookup paths.
- Keep large PDFs/blobs in S3.

## AI Cost Event Contract

Every AI or document-heavy action should emit a cost-observation event with:

- Tenant/workspace ID.
- User ID.
- Matter ID where applicable.
- Action type: query, upload, import, packet, provider refresh, embedding,
  generation.
- Provider/model.
- Input tokens.
- Output tokens.
- Embedding count.
- Document count/page count if relevant.
- Cache hit/miss.
- Estimated cost.
- Success/failure.
- Latency.

Do not include prompt bodies, document text, or AI output text in cost events.

## First Upgrade Order

Upgrade in this order when pain is proven:

1. CloudWatch/log retention discipline and dashboards.
2. Atlas backup-capable tier for real lawyer data.
3. S3 lifecycle/versioning tuned to deletion/export policy.
4. Worker capacity for document processing.
5. AI cost controls and model routing.
6. Observability tool such as Sentry/PostHog if logs are insufficient.

Delay:

- Multi-region.
- Enterprise SIEM.
- Datadog.
- PrivateLink/VPC peering unless network posture requires it.
- Complex FinOps dashboards before basic budgets work.

## Browser/Home Checklist

- [ ] Create AWS monthly budget.
- [ ] Add founder email to budget alerts.
- [ ] Create separate service budgets for AI/Bedrock, S3, CloudWatch, and data
      transfer once usage starts.
- [ ] Confirm no log group has indefinite retention.
- [ ] Confirm S3 buckets block public access.
- [ ] Confirm Secrets Manager/SSM split.
- [ ] Confirm Atlas MFA, owner, database users, network access, and backup
      posture.
- [ ] Run one Atlas restore drill before real lawyer data beta.
- [ ] Record cost events for upload/query/import/packet/provider/model actions.

## Official References

- AWS Budgets:
  <https://docs.aws.amazon.com/cost-management/latest/userguide/budgets-managing-costs.html>
- S3 lifecycle management:
  <https://docs.aws.amazon.com/AmazonS3/latest/userguide/object-lifecycle-mgmt.html>
- CloudWatch log groups and retention:
  <https://docs.aws.amazon.com/AmazonCloudWatch/latest/logs/Working-with-log-groups-and-streams.html>
- AWS Secrets Manager:
  <https://docs.aws.amazon.com/secretsmanager/latest/userguide/intro.html>
- AWS Systems Manager Parameter Store:
  <https://docs.aws.amazon.com/systems-manager/latest/userguide/systems-manager-parameter-store.html>
- MongoDB Atlas dedicated cluster backups:
  <https://www.mongodb.com/docs/atlas/backup/cloud-backup/dedicated-cluster-backup/>
