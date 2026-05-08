# OmInsights Developer Onboarding

Goal: a new team member with GitHub org access can run any single OmInsights service in under 30 minutes without cloning unrelated service repos.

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
gh repo clone ominsights/om-insights-admin-portal-ui
gh repo clone ominsights/om-insights-infra
gh repo clone ominsights/ominsights-shared
```

Normal service development does not require cloning `ominsights-shared`; services install the pinned package from CodeArtifact.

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
cd om-insights-admin-portal-ui/admin-portal
npm install
npm start
```

Production build check:

```bash
npm run build -- --configuration=production
```

## 6. Local Shared-Layer Development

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

## Troubleshooting

| Symptom | Check |
|---------|-------|
| `No matching distribution found for ominsights-shared` | Run the CodeArtifact login command again. |
| `ExpiredToken` from pip | CodeArtifact tokens expire; rerun `make setup-codeartifact`. |
| `MONGODB_URI` errors | Copy `.env.example` to `.env` and fill local/test values. |
| Service starts but downstream calls fail | Start the dependent service listed in [REPO_MAP.md](REPO_MAP.md). |
| UI API calls fail | Confirm Business Service is on `http://localhost:8005`. |
