# OmInsights MongoDB Atlas Browser Runbook

Status: Executed for safe demo/free-tier setup; real-data hardening pending
Last updated: 2026-05-06
Scope: MongoDB Atlas organization/project setup for India Legal beta

This runbook prepares MongoDB Atlas setup without creating paid resources. The
company Atlas account, organization, project, and free Mumbai deployment are
ready for safe demo data. Database-user secrets and any future
paid/backup-capable tier remain outside Codex.

## Lean-Scalable Recommendation

Use MongoDB Atlas, AWS provider, Mumbai region.

Recommended structure:

- Organization: `OmInsights`
- Project: `ominsights-beta`
- Cloud provider: AWS
- Region: Mumbai, India / Atlas region `AP_SOUTH_1`
- App metadata/document metadata database: Atlas
- Documents/artifacts themselves: S3, not Atlas

## Cluster Strategy

Use different posture by beta stage:

- Demo/pre-beta with safe data: free or lowest-cost Atlas tier is acceptable if
  no real privileged matter data is stored.
- Real lawyer data beta: use a tier and backup configuration that supports
  restore drills and production-style access controls. Do not rely on a free
  cluster if backup/restore is a go/no-go gate.
- Paid/scaling beta: move to dedicated cluster with explicit backup retention,
  metrics, index review, and cost monitoring.

Founder judgment: MongoDB Atlas should stay simple, but real legal data needs a
restore path. Saving a few dollars by skipping backups is not worth it.

## Execution Notes From 2026-05-06

- Owner email chosen: `mongo-admin@ominsights.in`, routed to the founder.
- Organization created: `OmInsights`.
- Project created/renamed: `ominsights-beta`.
- Org-level MFA requirement enabled.
- Security contact target: `security@ominsights.in`; verify in Atlas settings
  after the deployment flow is complete.
- Free deployment configuration created:
  - Cluster: `ominsights-beta-ap-south-1`
  - Tier: Free, `$0/hour`
  - Provider: AWS
  - Region: Mumbai / `ap-south-1`
  - Automated security setup: off
  - Sample dataset: off
- Database users created:
  - `ominsights_beta_admin`: admin/control user with `atlasAdmin @ admin`.
  - `ominsights_beta_app`: app runtime user with read/write access, restricted
    to the `ominsights-beta-ap-south-1` cluster.
- Network access: limited to the founder's current IP allowlist entry. No broad
  `0.0.0.0/0` access was observed.
- Real-data blocker: backup/restore posture, tighter app DB privileges,
  production network access, Secrets Manager/SSM wiring, Business Service index
  verification, and one restore drill.

Avoid long-term Atlas ownership under a personal Gmail once branded email is
active.

Project naming recommendation:

- Organization: `OmInsights`
- Project: `ominsights-beta`
- Cluster: `ominsights-beta-ap-south-1`

## Browser Setup Steps

1. Sign up or sign in to MongoDB Atlas with founder-controlled email. Done with
   `mongo-admin@ominsights.in`.
2. Enable MFA. Done at org policy level; founder account MFA remains founder
   owned.
3. Create organization `OmInsights`. Done.
4. Create project `ominsights-beta`. Done.
5. Choose AWS as cloud provider. Done.
6. Choose Mumbai / `AP_SOUTH_1` if available for the selected tier. Done for
   the Free tier.
7. Create a cluster appropriate for beta stage. Done for safe demo data with
   Free/Mumbai.
8. Create separate database users. Done for admin/control and app runtime.
9. Restrict database users to the required cluster where available. Done for
   the app runtime user.
10. Configure network access. Done for safe demo with founder current IP only:
    - Development: temporary founder IP allowlist only.
    - Production: app egress IPs, VPC/private connectivity later if justified.
    - Avoid `0.0.0.0/0` for real beta.
11. Configure backups before real data beta. Pending.
12. Create indexes needed by Business Service legal/document metadata paths.
    Pending verification.
13. Run one backup/restore or snapshot recovery drill before real data beta.
    Pending.
14. Record connection string only in Secrets Manager/SSM or secure env store.
    Pending; do not write real credentials into repo docs.

## Database User Rules

- Separate Atlas users from database users.
- Atlas users manage the control plane.
- Database users are used by the app to connect to MongoDB.
- Do not use an Atlas organization owner account as an app database user.
- Do not reuse a single admin database user across app, local dev, scripts, and
  migration jobs.
- Rotate database passwords before real data beta.
- The current app user is acceptable for safe demo setup, but before real lawyer
  data, tighten privileges to the smallest database/collection scope the
  Business Service actually needs.

## Backup Rules

- Free-tier clusters may not provide the backup controls needed for real beta.
- Continuous Cloud Backup can increase monthly cost; enable it only when the
  recovery requirement justifies it.
- Before real data beta, perform one restore drill and document the result.
- If region changes later, review backup billing and retention behavior.

## Cost Guardrails

- Keep documents and large blobs in S3.
- Keep Atlas for metadata, matter state, search metadata, and application
  records.
- Avoid storing full raw provider snapshots forever.
- Watch index growth and query patterns before upgrading.
- Upgrade Atlas before app code gets contorted around underpowered database
  limits.

## MongoDB For Startups Timing

Do not apply too early.

Apply after:

- Domain exists.
- Website is live.
- Company email works.
- Atlas organization/project exists.
- Product story and usage case are clear.

MongoDB for Startups currently advertises Atlas credits, Voyage AI tokens,
technical expertise, and support for eligible startups. The program also
mentions expanded partner credits with Fireworks AI and Temporal. Verify
eligibility at application time.

## Official References

- MongoDB for Startups:
  <https://www.mongodb.com/solutions/startups>
- Atlas AWS regions:
  <https://www.mongodb.com/docs/atlas/reference/amazon-aws/>
- Atlas cluster authentication and MFA:
  <https://www.mongodb.com/docs/atlas/security/config-db-auth/>
- Atlas database users:
  <https://www.mongodb.com/docs/atlas/security-add-mongodb-users/>
- Atlas dedicated cluster backups:
  <https://www.mongodb.com/docs/atlas/backup/cloud-backup/dedicated-cluster-backup/>
