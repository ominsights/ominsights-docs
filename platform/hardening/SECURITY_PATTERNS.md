# Security Patterns

Status: required pattern guide for new OmInsights environment variables, secrets, service URLs, external providers, and cross-service calls.  
Last updated: 2026-05-08.

## Secret Classification Taxonomy

| Classification | Definition | Examples | Allowed Sources | Never Allowed |
|---|---|---|---|---|
| `credential` | API key, password, provider token, webhook secret, OAuth client secret | `OPENAI_API_KEY`, `LLAMAPARSE_API_KEY`, `RAZORPAY_KEY_SECRET`, eCourts token | Root `.env.local` for launcher, shell exports for standalone runs, AWS Secrets Manager, operator vault | Source code, docs, UI bundles, logs |
| `connection` | Connection string that includes or can include credentials | `MONGODB_URI`, `REDIS_URL` when authenticated | Root `.env.local` for launcher, shell exports for standalone runs, AWS Secrets Manager, SSM only if no secret material | Source code, docs, logs |
| `service_url` | Environment-specific endpoint without secret material | `CONTEXT_ENGINE_URL`, `MCP_SERVER_URL`, API Gateway URL | Root `.env.example`, service `.env.example`, SSM, CDK context/env | Hardcoded prod-only values in reusable code |
| `config_value` | Timeout, feature flag, model name, limit, region | `CONTEXT_ENGINE_QUERY_TIMEOUT_SECONDS`, `PARSER_PROVIDER` | YAML, root `.env.example`, service `.env.example`, SSM, CDK env | Hidden direct `os.getenv()` in business logic |
| `signing_key` | Cryptographic signing or verification material | `JWT_SECRET_KEY`, `JWT_PRIVATE_KEY`, HMAC webhook secret | Root `.env.local` for launcher, shell exports for standalone runs, AWS Secrets Manager | Source code, docs, UI bundles, logs |

## Resolution Pattern

| Class | Local Resolution | Production Resolution | Validation |
|---|---|---|---|
| `credential` | Direct env var in root `.env.local` for `start_all.sh`, or shell-exported values for standalone runs | `*_SECRET_NAME` points to Secrets Manager secret containing `{"value":"..."}` | Strict profiles fail fast if required |
| `connection` | Direct env var with local or private URI | Secrets Manager for URIs with credentials; SSM only for non-secret endpoints | Strict profiles fail fast if required |
| `service_url` | Direct env var or Angular environment config | SSM parameter, CDK context, or stack output | Strict profiles require explicit non-wildcard/public-safe value |
| `config_value` | YAML local default plus env override in config loading layer | YAML plus SSM/CDK env override | Validate type/range when risk is high |
| `signing_key` | Direct local env key | Secrets Manager key or keypair reference | Fail fast; plan rotation before changing |

## Naming Convention

| Area | Pattern | Example |
|---|---|---|
| Env var for direct credential | `PROVIDER_PURPOSE` or existing provider canonical name | `OPENAI_API_KEY`, `RAZORPAY_WEBHOOK_SECRET` |
| Env var for secret indirection | Same base plus `_SECRET_NAME` | `OPENAI_API_KEY_SECRET_NAME`, `JWT_SECRET_NAME` |
| Service URL | `{SERVICE}_URL` | `CONTEXT_ENGINE_URL`, `BUSINESS_SERVICE_URL` |
| Internal shared key | `{DIRECTION_OR_SERVICE}_API_KEY` | `CONTEXT_ENGINE_API_KEY`, `INTERNAL_SERVICE_API_KEY` |
| Timeout | `{CALL_OR_PROVIDER}_TIMEOUT_SECONDS` | `LEGAL_ECOURTS_INDIA_TIMEOUT_SECONDS` |
| Feature flag | Positive boolean name ending in `_ENABLED` or `_MODE` | `CUSTOM_TOOL_AUTHORING_ENABLED`, `RAZORPAY_TEST_MODE` |
| Secrets Manager path | `ominsights/{env}/{secret-name}` | `ominsights/prod/openai-api-key` |
| SSM parameter path | `/ominsights/{env}/{service-or-infra}/{parameter}` | `/ominsights/prod/context-engine/llm-provider` |
| CDK constant | `PROD_{NAME}_SECRET_NAME` or explicit SSM path | `PROD_CONTEXT_ENGINE_API_KEY_SECRET_NAME` |
| Settings field | Lower snake case matching env without prefix noise | `context_engine_api_key_secret_name` |

Aliases are allowed only for migration. Example: `CE_API_KEY` may remain as a legacy alias for `CONTEXT_ENGINE_API_KEY`, but new code should use the canonical name.

## Env File Convention

Use exactly one tracked template for each local runtime path:

- Root `.env.example` is the multi-service launcher template for `start_all.sh`.
- Root `.env.local` is the untracked local launcher values file.
- Service `.env.example` is the tracked standalone/CI reference template.
- Service `.env` files are not part of the standard workspace workflow. Use
  root `.env.local` for local multi-service runs, or export values in the shell
  for standalone service runs using `.env.example` as the reference.

Do not add service-level `.env.example` files. They duplicate
`.env.example`, are not loaded by current standalone defaults, and create
configuration drift for future agents. `.env.locla` is a typo and must never be
documented or supported.

## Cold-Start Validation Pattern

Strict environments are `stage`, `staging`, `prod`, and `production`.

Rules:
- Credentials, connection strings, signing keys, and required service URLs must be validated before serving requests.
- Defaults are allowed only for safe `config_value` settings and local-only URLs.
- Validation error messages must name missing keys, not print values.
- Secret resolution must happen before validation, so `*_SECRET_NAME` works in prod.
- Dev/test shortcuts must be guarded by explicit profile checks.

Example:

```python
if settings.is_strict_environment and not settings.context_engine_api_key:
    raise ValueError("Missing required strict-environment settings: CONTEXT_ENGINE_API_KEY or CONTEXT_ENGINE_API_KEY_SECRET_NAME")
```

## Cross-Service Auth Pattern

| Call | Header | Owner | Rule |
|---|---|---|---|
| Browser -> Business Service | `Authorization: Bearer <jwt>` | Business Service | Browser gets tokens only, never signing keys |
| Business Service -> Context Engine | `X-API-Key` | Business Service settings and CE startup | Key is server-side only; never Angular |
| Context Engine -> Business Service internal routes | `X-Internal-Service-Key` | CE config and BS internal auth | Required for KB resolve/usage and turn signals |
| Context Engine -> MCP sidecar | Localhost HTTP/SSE | CE/MCP deployment | No public browser path |
| External provider webhook -> Business Service | Provider signature header | Provider adapter/service | Verify before mutating product state |

When adding a new service-to-service call:
1. Decide whether existing internal key is appropriate or a new directional key is needed.
2. Add the key to settings/config with direct env and `*_SECRET_NAME` support.
3. Add startup validation for strict profiles.
4. Wire CDK/Secrets Manager/SSM.
5. Document the call in `ENVIRONMENT_AND_SECRETS_MAP.md`.
6. Add tests for missing key and wrong key behavior.

## What Must Never Happen

- Never commit real credentials, connection strings, JWT secrets, webhook secrets, provider tokens, or private keys.
- Never put any credential or signing key in Angular `environment*.ts`, static assets, or generated bundles.
- Never print credential values in startup logs, exception logs, debug middleware, traces, responses, or test snapshots.
- Never use real working credentials as default values in YAML, Python, TypeScript, CDK, or docs.
- Never let production work because a local default quietly points at a real external dependency.
- Never use provider-secret presence as business logic. Example: parser selection must use `PARSER_PROVIDER`, not "if LlamaParse key exists."
- Never introduce direct browser calls to Context Engine, MCP, File Processing, S3, Redis, MongoDB, or provider APIs.
- Never add a new external dependency with only a route-level env read; it needs settings/config, adapter ownership, timeouts, validation, and prod wiring.

## Adding A New External Dependency Checklist

Use this checklist before merge:

- Add settings/config fields:
  - Direct credential env var for local use.
  - `*_SECRET_NAME` field for deployed use.
  - Service URL and timeout fields where applicable.
- Add safe service `.env.example` placeholders with comments. Add root
  `.env.example` entries only when the value is required by `start_all.sh`
  or another root-level launcher.
- Add Secrets Manager path and SSM/CDK wiring.
- Add IAM permissions with scoped resources.
- Add startup validation for strict profiles.
- Add adapter/client boundary with timeout, retry, and sanitized errors.
- Verify `StructuredLogger`/`SensitiveDataFilter` redacts the provider key shape.
- Verify dev body logging redacts raw text and structured JSON values.
- Verify Angular production bundle contains no provider values.
- Update `ENVIRONMENT_AND_SECRETS_MAP.md`.
- Add or update playbook/steering references if the dependency creates a new recurring rule.

## Profile System Rules

| Rule | Why |
|---|---|
| `ENVIRONMENT=local/dev/development/test/testing` may use localhost defaults and dev body logs | Local productivity |
| `ENVIRONMENT=stage/staging/prod/production` must fail fast on required credentials and URLs | Prevent silent production drift |
| A profile name not in the local allowlist must be treated as non-local for logging and auth | Avoid "staging" accidentally behaving like dev |
| Feature flags must have explicit safe production defaults | Avoid beta/write paths opening by accident |
| UI feature flags are UX gates only | Backend owns entitlements and data truth |

## Logging And Redaction Pattern

Structured logs must use `StructuredLogger` and shared filters.

Minimum redaction coverage:
- Key names containing password, secret, api key, credential, authorization, access token, refresh token, private key.
- MongoDB URIs with credentials.
- OpenAI keys (`sk-*` shapes).
- LlamaParse keys (`llx-*` shapes).
- eCourts token shapes.
- Razorpay key/secret shapes.
- JWT bearer tokens.
- Email/phone in dev body logs.

Startup logs may include:
- Environment name.
- Service name.
- Non-secret endpoint hostnames after credential stripping.
- Config flags and model names.

Startup logs must not include:
- Raw `MONGODB_URI`.
- API keys.
- JWT secrets or private keys.
- Provider tokens.
- Webhook secrets.
- Full request/response bodies outside local/dev/test.

## Trace ID Propagation Map

| Hop | Current Header/Field | Required Behavior |
|---|---|---|
| Browser -> BS | Existing request headers plus BS logging trace | Preserve incoming trace header if present; otherwise BS creates/returns service trace |
| BS -> CE | Request body and HTTP headers | Forward or create `trace_id` and keep it in BS/CE logs |
| CE internal pipeline | `request.state.trace_id`, response `X-Trace-Id`, `context_strategy.actual` | Use one trace id through phases, cache, grounding, and post-turn hooks |
| CE -> MCP | MCP request metadata includes `trace_id` when available | MCP execution logs must persist same trace |
| CE -> BS internal KB | `X-Internal-Service-Key` plus trace metadata/header where supported | BS internal logs should include same trace |
| FP router -> worker | SQS message attributes or payload metadata | Preserve document/job trace in router and worker logs |

Follow-up standard: any new cross-service call must state how `trace_id` is carried before merge.

## Rotation Standard

| Secret Type | Rotation Standard |
|---|---|
| API provider key | Rotate in provider dashboard, update Secrets Manager, restart affected ECS tasks/Lambda containers |
| JWT signing key | Plan coordinated rotation with dual-key support or forced logout; never hot-swap silently |
| Cross-service API key | Rotate both caller and receiver together; use deployment window |
| Webhook secret | Update provider dashboard and service secret in one window; verify old signature rejection |
| MongoDB URI | Update Atlas/user first, then Secrets Manager, then restart clients |

## Review Questions For Future Agents

- Is this value a credential, connection, service URL, config value, or signing key?
- Does local have a safe placeholder and production have a secret/SSM source?
- Does startup fail before serving requests if the value is required?
- Could this value appear in a log, trace, error response, screenshot, test fixture, or Angular bundle?
- Does the secrets map explain who owns it and what breaks if missing?
- Is the name consistent with existing settings and CDK conventions?
