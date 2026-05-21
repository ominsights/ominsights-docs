# Legal eCourts Provider Production Readiness

Status: current runtime guidance as of 2026-05-08.

## Why "Court Check Unavailable" Appears

The legal matter **Check Updates** action calls Business Service:

```text
POST /v1/businesses/me/verticals/legal/matters/{matter_id}/check-updates
```

Business Service then calls the eCourts adapter. If no provider token is available in runtime settings, the
adapter returns a typed provider-unavailable result and the UI shows a friendly warning instead of crashing.
That warning is correct for an unconfigured local or production environment.

## Local Development Setup

Store the token only in the untracked Business Service `.env` file or an ephemeral shell variable:

```bash
LEGAL_ECOURTS_INDIA_API_TOKEN=<token>
LEGAL_ECOURTS_INDIA_AUTH_MODE=bearer
LEGAL_ECOURTS_INDIA_TIMEOUT_SECONDS=15
```

Restart Business Service after changing `.env`; `get_settings()` is cached per process.

To validate the provider without printing the token:

```bash
cd /Users/yaswanthmuppala/Om_Projects/om-insights-business-service
python3 tests/verticals/legal/live_provider_validation.py
```

## Production Setup

Production must not use a direct token environment variable. Store the token in AWS Secrets Manager:

```bash
aws secretsmanager create-secret \
  --region ap-south-1 \
  --name ominsights/prod/legal/ecourts-india-api-token \
  --secret-string '<token>'
```

For updates or rotations:

```bash
aws secretsmanager put-secret-value \
  --region ap-south-1 \
  --secret-id ominsights/prod/legal/ecourts-india-api-token \
  --secret-string '<rotated-token>'
```

The Business Service CDK stack passes this secret name through
`LEGAL_ECOURTS_INDIA_API_TOKEN_SECRET_NAME`, and runtime settings resolve the actual token from Secrets
Manager.

## Release Checklist

- Rotate any token that was pasted into chat, logs, shell history, or ticketing systems before real production use.
- Confirm the secret exists in `ap-south-1` and the Lambda role has `secretsmanager:GetSecretValue`.
- Deploy Business Service after the secret exists.
- Run **Check Updates** on a known valid CNR and confirm the response is not `provider_unavailable`.
- If the provider requires query-parameter auth instead of bearer auth, set
  `LEGAL_ECOURTS_INDIA_AUTH_MODE=query_param` and confirm `LEGAL_ECOURTS_INDIA_API_KEY_QUERY_PARAM` with the provider.
