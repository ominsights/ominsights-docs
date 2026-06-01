# OmInsights Developer Onboarding

Goal: a new team member with GitHub access can run any single OmInsights service
in under 30 minutes without cloning unrelated service repos or guessing where
shared packages, secrets, or run commands live.

## 1. Get Access

- GitHub organization: `ominsights`
- AWS account: `119623945317`
- AWS region: `ap-south-1`

Install the baseline local toolchain:

| Tool | Use |
|------|-----|
| Python 3.11 | Python services and shared package |
| Node.js 20+ | Current Angular/CDK tooling. Do not use older Node 18 for the Angular 21 UI. |
| AWS CLI | CodeArtifact and AWS verification |
| Docker | Lambda/container packaging checks |

Confirm GitHub access:

```bash
gh auth status
gh repo list ominsights --limit 20
```

Confirm AWS access:

```bash
aws sts get-caller-identity
```

The current GitHub owner is a bootstrap user account, not a true organization.
Until the org migration happens, the founder grants access through per-repo
collaborator invites. See
[DEVELOPER_ACCESS_RUNBOOK.md](company/infrastructure/DEVELOPER_ACCESS_RUNBOOK.md)
for the full access and secrets request path.

## 2. Configure Private Python Packages

Run once per machine, and again when the CodeArtifact token expires:

```bash
aws codeartifact login --tool pip --domain ominsights --domain-owner 119623945317 --repository ominsights-python --region ap-south-1
```

This configures `pip` so `pip install -r requirements.txt` can install `ominsights-shared` from AWS CodeArtifact.

Optional helper:

```bash
./scripts/configure-codeartifact-pip.sh
```

## 3. Clone The Repo You Need

Clone only the service you are working on:

```bash
gh repo clone ominsights/om-insights-business-service
gh repo clone ominsights/om-insights-context-engine
gh repo clone ominsights/om-insights-mcp-servers
gh repo clone ominsights/om-insights-file-processing
gh repo clone ominsights/om-insights-ui
gh repo clone ominsights/om-insights-infra
gh repo clone ominsights/ominsights-shared
```

Normal service development does not require cloning `ominsights-shared`; services install the pinned package from CodeArtifact.

### Which repo do I clone for this task?

| Task | Clone first | Clone only if needed |
|------|-------------|----------------------|
| Legal matter readiness | `om-insights-business-service`, `om-insights-ui` | `om-insights-context-engine`, `om-insights-mcp-servers` when changing AI/tool behavior |
| AI answer quality | `om-insights-context-engine`, `om-insights-mcp-servers` | `om-insights-business-service` when query proxy/contracts change |
| Document upload/search | `om-insights-business-service`, `om-insights-file-processing`, `om-insights-mcp-servers` | `om-insights-ui` when upload/search UX changes |
| Shared utility | `ominsights-shared` | Every importing service for downstream verification |
| Billing | `om-insights-business-service`, `om-insights-ui` | `om-insights-infra` when AWS/payment infra changes |
| Infra/deploy | `om-insights-infra` | The affected service repo |
| UI/UX only | `om-insights-ui` | Business Service only if API contract changes |

## 4. Run A Python Service

Every Python service uses the same command shape:

```bash
cp .env.example .env
make setup-codeartifact
make install
make verify
make run
```

Run tests:

```bash
make test
```

## 5. Run The UI

```bash
cd om-insights-ui
npm install
npm start
```

Production build check:

```bash
npm run build -- --configuration=production
```

## 6. Run The Full Local Stack

Use the full stack only when a task crosses service boundaries. For startup
order, ports, and env alignment, follow
[LOCAL_FULL_STACK_RUNBOOK.md](operations/LOCAL_FULL_STACK_RUNBOOK.md).

Short version:

1. Start MongoDB and Redis, or confirm configured external dev services.
2. Start MCP on `8001`.
3. Start Context Engine on `8000`.
4. Start Business Service on `8005`.
5. Start UI on `4200`.
6. Start File Processing only when testing document processing.

## 7. Local Shared-Layer Development

Only clone `ominsights-shared` when editing shared code.

```bash
gh repo clone ominsights/ominsights-shared
cd ominsights-shared
pip install -e ".[dev]"
python -m pytest tests
```

To test a local shared edit inside a service:

```bash
cd ../om-insights-business-service
make install
make install-local-shared
make test
```

Remove the editable override before verifying a packaged install.

For the release flow, version bumps, downstream pins, and rollback, use
[SHARED_PACKAGE_RELEASE_PLAYBOOK.md](operations/SHARED_PACKAGE_RELEASE_PLAYBOOK.md).

## 8. Request Access Or Secrets

Do not copy real secrets into docs, Slack, PRs, or tickets. Ask the founder or
service owner for the narrow access needed for your task. The request should say:

- Which repo or service you are working on.
- Whether you need local dev, CI, staging, or production access.
- Which provider you need: GitHub, AWS/CodeArtifact, MongoDB Atlas, OpenAI,
  Bedrock, Razorpay, legal providers, domain/email, or admin tooling.
- When the access can expire.

Follow the validation commands in
[DEVELOPER_ACCESS_RUNBOOK.md](company/infrastructure/DEVELOPER_ACCESS_RUNBOOK.md)
after access is granted.

## 9. Open A Good PR

Every private repo has a repo-local `.github/pull_request_template.md`. Fill it
out instead of relying on global defaults; the current private `.github` repo is
not a valid global default community-file source.

Before opening a PR:

```bash
make verify
make test
```

For UI:

```bash
npm run validate:ui-boundaries
npm run typecheck
CI=true npm run build -- --configuration=production
npm run validate:prod-build
```

For infra:

```bash
python -m compileall app.py stacks config ominsights_constructs
cdk synth --context env=prod --context allow_missing_alarm_subscriber=true
```

GitHub Free currently blocks enforced branch protection on private repos for the
bootstrap account, so founder review and passing CI are the operating gate until
the paid-plan or org-migration trigger is reached.

## Troubleshooting

| Symptom | Check |
|---------|-------|
| `No matching distribution found for ominsights-shared` | Run the CodeArtifact login command again. |
| `ExpiredToken` from pip | CodeArtifact tokens expire; rerun `make setup-codeartifact`. |
| `MONGODB_URI` errors | Copy `.env.example` to `.env` and fill local/test values. |
| Service starts but downstream calls fail | Start the dependent service listed in [REPO_MAP.md](REPO_MAP.md). |
| UI API calls fail | Confirm Business Service is on `http://localhost:8005`. |
