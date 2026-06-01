# Developer Access Runbook

Status: Current bootstrap process
Last updated: 2026-05-29
Scope: Access requests for local development, CI, and beta operations

This runbook tells a new developer who grants access, what to ask for, and how
to validate that the access works. It must never contain real secret values.

## Request Format

Send the founder or service owner a short request with:

- Name and GitHub username.
- Task or ticket.
- Repos needed.
- Environment needed: local dev, CI, staging, or production.
- Providers needed: GitHub, AWS/CodeArtifact, MongoDB Atlas, OpenAI, Bedrock,
  Razorpay, legal providers, domain/email, or admin tools.
- Expected access duration.

Use least privilege. Production access is not needed for ordinary local service
development.

## GitHub Access

Current state: `ominsights` is a bootstrap GitHub user account, not a true
organization. Access is granted through per-repo collaborator invites until the
org migration happens.

Request:

- Repos needed for the task.
- Whether write access is required or read-only is enough.
- Whether GitHub Actions logs or settings access is required.

Validate:

```bash
gh auth status
gh repo view ominsights/om-insights-business-service
gh repo view ominsights/ominsights-shared
```

If `gh repo view` fails, the collaborator invite is missing, expired, or for the
wrong GitHub account.

## AWS CLI And CodeArtifact

AWS account: `119623945317`
Default region: `ap-south-1`
CodeArtifact domain: `ominsights`
Python repository: `ominsights-python`

Request:

- AWS CLI profile or SSO access for local development.
- CodeArtifact read access for Python package installs.
- CDK deploy access only for infra/deploy tasks.

Validate identity:

```bash
aws sts get-caller-identity
```

Validate CodeArtifact endpoint:

```bash
aws codeartifact get-repository-endpoint \
  --domain ominsights \
  --domain-owner 119623945317 \
  --repository ominsights-python \
  --format pypi \
  --region ap-south-1
```

Configure local pip:

```bash
aws codeartifact login \
  --tool pip \
  --domain ominsights \
  --domain-owner 119623945317 \
  --repository ominsights-python \
  --region ap-south-1
```

Validate shared package access:

```bash
python -m pip install --dry-run ominsights-shared==0.6.7
```

CI uses the read-only OIDC role
`arn:aws:iam::119623945317:role/ominsights-codeartifact-read-prod`. Do not add
long-lived AWS keys to GitHub secrets for package installs.

## MongoDB Atlas

Request:

- Project access level needed.
- Local dev database access or read-only inspection access.
- Network allow-list requirement, if local IP access is needed.

Validate through the relevant service smoke command after `.env` is filled:

```bash
cp .env.example .env
make verify
```

Never commit `MONGODB_URI`, database passwords, or Atlas private endpoint values.

## OpenAI And Bedrock

Request OpenAI only when a task requires real model calls. Prefer test keys or
provider stubs for local unit tests.

Validate OpenAI locally by confirming the service-specific `.env` contains an
`OPENAI_API_KEY` value and running the narrow smoke/test command for that
service. Do not paste the key into logs or docs.

For Bedrock, request AWS IAM access to the required environment and model
permissions. Validate identity first:

```bash
aws sts get-caller-identity
```

Then run the service smoke test that exercises Bedrock only if the task requires
live provider behavior.

## Razorpay Test Mode

Request Razorpay test-mode access for billing work only.

Needed values are service-specific and should be placed in local `.env` files
from `.env.example` placeholders. Never commit Razorpay keys or webhook secrets.

Validate by running the Business Service billing tests or the narrow local flow
documented in the billing task.

## Legal Providers

Legal provider credentials may include eCourts or other source-system access.
Request these only for provider integration, beta QA, or production-readiness
work.

Validate with the narrow provider smoke script or test specified by the legal
task. If no smoke exists, record that as a gap in the task or PR.

## Domain, Email, And Admin Tools

Domain, DNS, email, and admin-console access are founder-controlled. Request
screen-share or founder execution unless the task explicitly requires delegated
admin access.

Related runbooks:

- [DNS_AND_EMAIL_SETUP_CHECKLIST.md](../domain-email/DNS_AND_EMAIL_SETUP_CHECKLIST.md)
- [TRUST_SITE_PUBLISHING_RUNBOOK.md](../domain-email/TRUST_SITE_PUBLISHING_RUNBOOK.md)
- [AWS_ACCOUNT_BROWSER_RUNBOOK.md](./AWS_ACCOUNT_BROWSER_RUNBOOK.md)

## Revocation

When a developer leaves or a contractor task ends:

1. Remove GitHub collaborator access from every repo.
2. Remove AWS/SSO/user access or rotate keys.
3. Remove MongoDB Atlas project access.
4. Rotate any provider keys that were directly shared.
5. Confirm no personal tokens remain in GitHub repo or environment settings.
