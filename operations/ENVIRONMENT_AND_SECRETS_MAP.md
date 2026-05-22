# Environment And Secrets Map

Status: current runtime map from the 2026-05-08 platform audit.
Scope: OmInsights UI, Business Service, Context Engine, MCP Server, File Processing, shared logging, and AWS/CDK wiring.
Secret handling: this document intentionally uses safe placeholders only. Real
values belong in root `.env.local` for the multi-service launcher, exported
operator shells for standalone service runs, operator vaults, AWS Secrets
Manager, or SSM as noted below.

## Profiles

| Profile | Meaning | Credential Source | Defaults Allowed |
|---|---|---|---|
| `local` | Developer machine or local multi-service launcher | Direct root `.env.local` values for `start_all.sh`, or shell-exported values based on service `.env.example` for standalone runs | Localhost URLs, local MongoDB, local CORS, dev body logs |
| `dev` / `development` | Non-production developer profile | Explicit test secrets from operator shell/vault/CI, never committed files | Local-safe defaults only |
| `stage` / `staging` | Deployed pre-production | Secrets Manager and SSM | No credential defaults; startup must fail fast |
| `prod` / `production` | Live production | Secrets Manager and SSM | No credential defaults; startup must fail fast |

## Local Env File Convention

Use one tracked example file per runtime path:

| File | Purpose | Tracked? | Contains Real Values? |
|---|---|---|---|
| Root `.env.example` | Multi-service launcher template for `start_all.sh` | Yes | No |
| Root `.env.local` | Developer's local multi-service values | No | Yes, local/test only |
| Service `.env.example` | Standalone/CI reference template for running that service from its repo | Yes | No |
| Service `.env` | Not part of the standard workspace workflow; prefer root `.env.local` or shell exports for standalone service runs | No | Yes, local/test only if deliberately created |

Do not add service-level `.env.example` files. They duplicate
`.env.example`, are not loaded by the current Python service defaults, and make
future agents guess which template is authoritative. There was no `.env.locla`
file found in the workspace during the 2026-05-08 cleanup; treat that spelling
as a typo, not a supported convention.

## Service Dependency Matrix

| From | To | Purpose | Auth | Configured By | Failure Mode |
|---|---|---|---|---|---|
| Browser UI | Business Service `/v1/*` | Auth, owner workspace, query proxy, documents, vertical APIs | User JWT in `Authorization` or cookie path | Angular `environment*.ts` `apiUrl`/`apiBaseUrl` | UI cannot load or authenticate |
| Business Service | MongoDB Atlas `business-service` | Product state, users, sessions, documents, KB, billing, legal vertical state | MongoDB URI credentials | Local `MONGODB_URI`; prod `ominsights/prod/mongodb-uri` | API health and all stateful routes fail |
| Business Service | Context Engine | AI query, session summary, style extraction, cache invalidation | `X-API-Key: CONTEXT_ENGINE_API_KEY` | Local `CONTEXT_ENGINE_API_KEY`/`CE_API_KEY`; prod `ominsights/prod/ce-api-key` | Query proxy fails or CE rejects requests |
| Context Engine | Business Service internal KB routes | KB resolve, KB usage, turn signals | `X-Internal-Service-Key: INTERNAL_SERVICE_API_KEY` | Local `INTERNAL_SERVICE_API_KEY`; prod `ominsights/prod/internal-service-api-key` | KB context and turn-signal tracking fail |
| Context Engine | MCP Server sidecar | Tool selection/execution and document search | Localhost sidecar transport; no app header | CE `MCP_SERVER_URL`, `MCP_TRANSPORT` | Tool execution and document search fail |
| MCP Server | MongoDB Atlas `mcp-server` | Tool catalog and execution logs | MongoDB URI credentials | Local `MONGODB_URI`; prod `ominsights/prod/mongodb-uri` | MCP startup or tool registry fails |
| MCP Server | MongoDB Atlas `business-service` | Reads `documents` and `document_chunks` for current retrieval data plane | Same MongoDB URI credentials | `BUSINESS_DATABASE=business-service` | Document search returns no evidence |
| File Processing | S3 documents bucket | Raw file and extracted artifact storage | Lambda IAM role | Local filesystem; prod SSM documents bucket | Upload processing cannot read/write artifacts |
| File Processing Router | Worker SQS FIFO queue | Validated document jobs | Lambda IAM role | Local empty; prod `/ominsights/prod/infra/worker-queue-url` | Documents never reach worker |
| File Processing Worker | MongoDB Atlas `business-service` | Document metadata and chunks | MongoDB URI credentials | Local `MONGODB_URI`; prod `ominsights/prod/mongodb-uri` | Processed chunks cannot persist |
| File Processing Worker | OpenAI or Bedrock embeddings | Document embeddings | API key or IAM role | `OPENAI_API_KEY`/secret or Bedrock IAM | Retrieval quality and vector writes fail |
| File Processing Worker | LlamaParse | Optional parser | API key | Local `LLAMAPARSE_API_KEY`; prod secret only if parser provider uses it | LlamaParse parser mode fails |
| Business Service | SQS input queue | Document-processing handoff | Lambda IAM role | Prod `/ominsights/prod/infra/input-queue-url` | Uploads cannot enqueue processing |
| Business Service | Razorpay | Payment orders and webhooks | Razorpay key id, key secret, webhook secret | Local direct env; prod Secrets Manager when live money enabled | Billing checkout/webhook validation fails |
| Business Service | eCourts India | Legal matter import/refresh provider | Bearer or query token | Local direct env; prod secret name | Legal import and refresh fail |
| Business Service | Indian Kanoon | Reserved legal authority-search provider | Provider token | Local direct env; prod secret name | Future authority lookup fails when enabled |

## Cross-Service Auth Map

| Direction | Header | Credential Name | Local Source | Prod Source | Notes |
|---|---|---|---|---|---|
| Browser -> BS | `Authorization: Bearer <jwt>` | JWT access token | Issued by BS using `JWT_SECRET_KEY` | Issued by BS using `ominsights/prod/jwt-secret` | Browser never receives signing key |
| BS -> CE | `X-API-Key` | `CONTEXT_ENGINE_API_KEY` / `CE_API_KEY` | Root `.env.local` or shell-exported standalone values | `ominsights/prod/ce-api-key` | Kept server-side only; must not be in Angular |
| CE -> BS internal | `X-Internal-Service-Key` | `INTERNAL_SERVICE_API_KEY` | Root `.env.local` or shell-exported standalone values | `ominsights/prod/internal-service-api-key` | Protects `/v1/business/{id}/knowledge-base/*` and turn-signal routes |
| CE -> MCP | None today | Sidecar localhost boundary | `MCP_SERVER_URL=http://127.0.0.1:8001/mcp` | `MCP_SERVER_URL=http://localhost:8001/mcp` in ECS task | Internal network boundary only |
| BS -> MCP invalidation | None today | Internal ALB boundary | `MCP_SERVER_URL` | `MCP_SERVER_URL=http://{alb-dns}` | App-level auth is not implemented for MCP internal invalidation |
| External provider -> BS webhook | Provider signature header | `RAZORPAY_WEBHOOK_SECRET` | Local env when testing | `RAZORPAY_WEBHOOK_SECRET_NAME` | Required before live-money webhooks |

## JWT Configuration

| Key/Variable | Purpose | Classification | Local Source | Local Value (or placeholder) | Prod Source | Required? | What Breaks If Missing |
|---|---|---|---|---|---|---|---|
| `JWT_SECRET_KEY` / `JWT_SECRET` | HMAC signing key for HS algorithms | signing_key | BS `.env.example`, root `.env.example` | `<jwt-signing-secret>` | `JWT_SECRET_NAME=ominsights/prod/jwt-secret` | Required in strict envs for HS* | Login, refresh, and auth dependency fail |
| `JWT_SECRET_NAME` | Secrets Manager indirection for signing key | config_value | BS `.env.example` | empty locally | BS CDK env | Required in prod unless direct key supplied | Startup validation fails in prod |
| `JWT_PRIVATE_KEY` | Private key for RS algorithms | signing_key | BS `.env.example` | empty | Secrets/env if RS* is enabled | Required only for RS* signing | Token creation fails |
| `JWT_PUBLIC_KEY` | Public key for RS algorithms | signing_key | BS `.env.example` | empty | Secrets/env if RS* is enabled | Required only for RS* verification | Token validation fails |
| `JWT_ALGORITHM` | Signing algorithm | config_value | BS `.env.example` | `HS256` | BS Lambda env/default | Required | Wrong tokens or validation failures |
| `JWT_ISSUER` | Issuer claim and OIDC metadata | config_value | BS `.env.example` | `http://localhost:8005` | API Gateway URL from SSM | Required | OIDC metadata and token verification drift |
| `JWT_AUDIENCE` | Audience claim | config_value | BS `.env.example` | `ominsights-clients` | Default/env | Required | Clients may reject tokens |
| `JWT_KEY_ID` | JWK key id | config_value | BS `.env.example` | `ominsights-default` | Default/env | Required | JWK rotation metadata is unclear |
| `ACCESS_TOKEN_EXPIRE_MINUTES` | Access token TTL | config_value | BS `.env.example` | `1440` | Default/env | Required | Token TTL drift |
| `REFRESH_TOKEN_EXPIRE_DAYS` | Refresh token TTL | config_value | BS `.env.example` | `7` | Default/env | Required | Refresh/session drift |

## Database Ownership

| Database | Owner | Collections/Use | Readers Outside Owner | Notes |
|---|---|---|---|---|
| `business-service` | Business Service | businesses, users, sessions, OTP, projects, documents, `document_chunks`, KB, billing, legal vertical state, turn signals | MCP reads documents/chunks; File Processing writes document artifacts through approved data plane | Product-state database |
| `context-engine` | Context Engine | `session_memory_checkpoints`, `eval_events`, future CE runtime memory/eval state | None by default | CE startup rejects `business-service` DB unless explicit test override |
| `mcp-server` | MCP Server | `tools`, `tool_executions`, future MCP runtime state | Business Service custom-tool control plane writes through approved repository path | MCP startup prefers `MCP_MONGODB_DATABASE` |

## Business Service Config

| Key/Variable | Purpose | Classification | Local Source | Local Value (or placeholder) | Prod Source | Required? | What Breaks If Missing |
|---|---|---|---|---|---|---|---|
| `ENVIRONMENT` | Runtime profile | config_value | `.env.example` | `dev` | BS Lambda env `prod` | Required | Startup validation and safety posture drift |
| `LOG_LEVEL` | Log verbosity | config_value | `.env.example` | `INFO` | Env/default | Optional | Harder debugging |
| `DEBUG` | Debug mode | config_value | `.env.example` | `true` local | Env/default false | Optional | Error verbosity drift |
| `SERVICE_NAME` | Structured log service name | config_value | `.env.example` | `business-service` | Env/default | Optional | Log attribution drift |
| `MONGODB_URI` | MongoDB connection string | connection | `.env.example` / local `.env` | `<mongodb-uri>` | `MONGODB_SECRET_NAME` resolves `ominsights/prod/mongodb-uri` | Required in strict envs | DB health and stateful APIs fail |
| `MONGODB_SECRET_NAME` | Secret name for MongoDB URI | config_value | `.env.example` | empty | BS CDK `ominsights/prod/mongodb-uri` | Required in prod unless direct URI supplied | Startup validation fails |
| `MONGODB_DATABASE` | Business DB name | config_value | `.env.example` | `business-service` | BS Lambda env | Required | Wrong DB or missing product state |
| `MONGODB_AUTO_CREATE_INDEXES` | Request-time index creation switch | config_value | `.env.example` | `false` | Env/default false | Optional | Local setup may need manual index creation |
| `BUSINESSES_COLLECTION` | Businesses collection | config_value | `.env.example` | `businesses` | Default/env | Required | Business lookup fails |
| `USERS_COLLECTION` | Users collection | config_value | `.env.example` | `users` | Default/env | Required | Auth/user lookup fails |
| `SESSIONS_COLLECTION` | Sessions collection | config_value | `.env.example` | `sessions` | Default/env | Required | Refresh/session tracking fails |
| `OTP_CODES_COLLECTION` | OTP collection | config_value | `.env.example` | `otp_codes` | Default/env | Required | Signup/login verification fails |
| `TURN_SIGNALS_COLLECTION` | CE post-turn analytics collection | config_value | `.env.example` | `turn_signals` | Default/env | Optional | Turn-signal tracking fails |
| `TURN_SIGNALS_TTL_DAYS` | Turn signal retention | config_value | `.env.example` | `90` | Default/env | Optional | Retention drift |
| `OTP_LENGTH` | OTP length | config_value | `.env.example` | `6` | Default/env | Required | OTP generation drift |
| `OTP_EXPIRY_MINUTES` | OTP TTL | config_value | `.env.example` | `10` | Default/env | Required | Verification expiry drift |
| `OTP_MAX_ATTEMPTS` | OTP retry limit | config_value | `.env.example` | `3` | Default/env | Required | Brute-force control drift |
| `SMTP_HOST` / `SMTP_PORT` | SMTP endpoint | service_url/config_value | `.env.example` | `smtp.gmail.com` / `587` | Env/default | Required when email OTP sends real mail | OTP email fails |
| `SMTP_USER` / `SMTP_PASSWORD` | SMTP credentials | credential | `.env.example` | empty placeholders | Secrets/env if enabled | Required for real SMTP | OTP email fails |
| `FROM_EMAIL` / `FROM_NAME` | Email sender | config_value | `.env.example` | `noreply@ominsights.in` / `OmInsights` | Env/default | Required for mail | Email metadata drift |
| `AWS_REGION` | AWS region | config_value | `.env.example` | `ap-south-1` | Lambda env | Required | AWS clients use wrong region |
| `DOCUMENT_PROCESSING_INPUT_QUEUE_URL` | SQS input queue URL | service_url | `.env.example` | empty local | SSM `/ominsights/prod/infra/input-queue-url` via BS CDK | Required for upload processing | Uploaded docs do not enqueue |
| `LEGAL_ORDER_PDF_DOWNLOAD_QUEUE_URL` | Legal order PDF worker SQS queue URL | service_url | `.env.example` | empty local | BS CDK-created FIFO queue | Required for production court-order PDF auto-download | Imported orders remain pending and users do not get linked PDFs |
| `OPENAI_API_KEY` | Optional BS AI enrichment key | credential | `.env.example` | empty | Not wired in BS CDK today | Optional/currently not core | Future enrichment fails |
| `OPENAI_MODEL` | Optional BS AI model | config_value | `.env.example` | `gpt-4o-mini` | Env/default | Optional | Future enrichment model drift |
| `FRONTEND_URL` | Allowed CORS origin and public app URL | service_url | `.env.example` | `http://localhost:4200` | CDK context/env `FRONTEND_URL` | Required in strict envs | CORS fails closed or validation fails |
| `RAZORPAY_KEY_ID` | Razorpay public checkout key id | credential | `.env.example` | empty | Env/SSM when live money enabled | Required when `RAZORPAY_TEST_MODE=false` | Checkout cannot initialize |
| `RAZORPAY_KEY_SECRET` / `RAZORPAY_KEY_SECRET_NAME` | Razorpay API secret | credential | `.env.example` | empty | Secrets Manager secret name | Required when live money enabled | Order creation fails |
| `RAZORPAY_WEBHOOK_SECRET` / `RAZORPAY_WEBHOOK_SECRET_NAME` | Razorpay webhook HMAC secret | credential | `.env.example` | empty | Secrets Manager secret name | Required when live money enabled | Webhook verification fails |
| `RAZORPAY_TEST_MODE` | Payment mode switch | config_value | `.env.example` | `true` | Env/default | Required | Live/test money ambiguity |
| `PAYMENT_CHECKOUT_IDEMPOTENCY_MINUTES` | Checkout replay window | config_value | `.env.example` | `30` | Env/default | Optional | Duplicate checkout behavior drift |
| `PAYMENT_ORDER_EXPIRY_MINUTES` | Razorpay order expiry | config_value | `.env.example` | `30` | Env/default | Optional | Stale orders linger |
| `ANNUAL_SUBSCRIPTION_GRACE_DAYS` | Subscription grace period | config_value | `.env.example` | `14` | Env/default | Optional | Billing access drift |
| `ANNUAL_RENEWAL_REMINDER_OFFSETS_DAYS` | Reminder schedule | config_value | `.env.example` | `30,14,7,1` | Env/default | Optional | Renewal notices drift |
| `OMINSIGHTS_GST_STATE_CODE` | GST state code | config_value | `.env.example` | `29` | Env/default | Optional | Tax metadata drift |
| `DEFAULT_DOMAIN` / `DEFAULT_SUBDOMAIN` | Fallback business scope | config_value | `.env.example` | `all` / `general` | Env/default | Optional | Default scope drift |
| `ENRICHMENT_TIMEOUT_SECONDS` | Legacy enrichment timeout | config_value | `.env.example` | `300` | Env/default | Optional | Enrichment timeout drift |
| `MAX_PAGES_TO_CRAWL` | Enrichment crawl limit | config_value | `.env.example` | `5` | Env/default | Optional | Cost/runtime drift |
| `MAX_FILE_SIZE_MB` / `MAX_FILES_PER_BUSINESS` | Upload limits | config_value | `.env.example` | `10` / `5` | Env/default | Required | Upload acceptance drift |
| `CUSTOM_TOOL_LIMIT_FREE` / `CUSTOM_TOOL_LIMIT_PRO` / `CUSTOM_TOOL_LIMIT_ENTERPRISE` | Plan tool limits | config_value | `.env.example` | `3` / `5` / empty | Env/default | Required | Entitlement drift |
| `CUSTOM_TOOL_AUTHORING_ENABLED` | Custom tool write gate | config_value | `.env.example` | `false` | BS Lambda env `false` | Required | Tool mutation path can open unexpectedly |
| `FILE_STORAGE_TYPE` | Storage backend | config_value | `.env.example` | `local` | BS Lambda env `s3` | Required | File API writes wrong backend |
| `S3_BUCKET_NAME` | Document bucket | service_url | `.env.example` | empty local | SSM documents bucket via BS CDK | Required when storage is `s3` | S3 reads/writes fail |
| `LOCAL_UPLOAD_DIR` | Local file directory | service_url | `.env.example` | `./uploads/documents` | Not prod | Required for local storage | Local uploads fail |
| `CONTEXT_ENGINE_URL` | CE internal endpoint | service_url | `.env.example` | `http://localhost:8000` | `http://{alb-dns}` via BS CDK | Required in strict envs | Query proxy fails |
| `CONTEXT_ENGINE_API_KEY` / `CE_API_KEY` | BS -> CE shared key | credential | `.env.example`, root `.env.example` | `<context-engine-api-key>` | `CONTEXT_ENGINE_API_KEY_SECRET_NAME` resolves `ominsights/prod/ce-api-key` | Required in strict envs | CE rejects BS requests |
| `CONTEXT_ENGINE_QUERY_TIMEOUT_SECONDS` | Browser query proxy timeout | config_value | `.env.example` | `55` | BS CDK `25` | Required | API Gateway timeout drift |
| `CONTEXT_ENGINE_SESSION_SUMMARY_TIMEOUT_SECONDS` | Session summary timeout | config_value | `.env.example` | `10` | Env/default | Required | Summary route hangs/fails |
| `INTERNAL_SERVICE_API_KEY` / `BS_INTERNAL_API_KEY` | CE -> BS internal key expected by BS | credential | `.env.example` | `<internal-service-api-key>` | `INTERNAL_SERVICE_API_KEY_SECRET_NAME` resolves `ominsights/prod/internal-service-api-key` | Required in strict envs | Internal KB/turn-signal calls fail |
| `MCP_SERVER_URL` | MCP internal endpoint for BS invalidation | service_url | `.env.example` | `http://localhost:8001` | `http://{alb-dns}` via BS CDK | Required for invalidation | Tool cache invalidation fails |
| `LEGAL_ECOURTS_INDIA_BASE_URL` | eCourts provider base URL | service_url | `.env.example` | `https://webapi.ecourtsindia.com` | Env/default | Required if provider enabled | eCourts calls fail |
| `LEGAL_ECOURTS_INDIA_API_TOKEN` / `LEGAL_ECOURTS_INDIA_API_TOKEN_SECRET_NAME` | eCourts token | credential | `.env.example` | empty | BS CDK `ominsights/prod/legal/ecourts-india-api-token` | Required when Legal import/refresh is enabled | eCourts import/refresh fails |
| `LEGAL_ECOURTS_INDIA_AUTH_MODE` | eCourts auth style | config_value | `.env.example` | `bearer` | BS Lambda env | Required if provider enabled | Provider auth fails |
| `LEGAL_ECOURTS_INDIA_API_KEY_QUERY_PARAM` | Query auth param name | config_value | `.env.example` | `api_key` | Env/default | Optional | Query-param mode fails |
| `LEGAL_ECOURTS_INDIA_TIMEOUT_SECONDS` | eCourts timeout | config_value | `.env.example` | `15` | Env/default | Required if provider enabled | Provider calls hang/fail |
| `MCP_INDIAN_KANOON_BASE_URL` | Indian Kanoon base URL for MCP legal authority search | service_url | MCP `.env.example` | `https://api.indiankanoon.org` | MCP env/default | Optional | Authority lookup points at wrong provider endpoint |
| `MCP_INDIAN_KANOON_PUBLIC_BASE_URL` | Public Indian Kanoon URL used in normalized source refs | service_url | MCP `.env.example` | `https://indiankanoon.org` | MCP env/default | Optional | User-facing source links point at API host instead of public documents |
| `MCP_INDIAN_KANOON_API_TOKEN` | Indian Kanoon token for MCP legal authority search | credential | MCP `.env.example` | empty | ECS Secrets Manager field `value` from `ominsights/prod/legal/indian-kanoon-api-token`; same env var in local/dev | Required when authority lookup is enabled | Authority lookup fails or silently returns provider auth errors |
| `MCP_INDIAN_KANOON_TIMEOUT_SECONDS` | Indian Kanoon timeout for MCP legal authority search | config_value | MCP `.env.example` | `12` | MCP env/default | Optional | Provider calls hang/fail |
| `MCP_INDIAN_KANOON_RESULT_LIMIT` | Maximum normalized authority results per provider search | config_value | MCP `.env.example` | `8` | MCP env/default | Optional | Too many/few authorities reach downstream synthesis |
| `MCP_INDIAN_KANOON_SEARCH_MAX_CITES` | Citation count requested from Indian Kanoon search | config_value | MCP `.env.example` | `5` | MCP env/default | Optional | Normalized citations are sparse |
| `MCP_INDIAN_KANOON_FRAGMENT_HYDRATION_LIMIT` | Number of top-ranked authorities hydrated through docfragment | config_value | MCP `.env.example` | `3` | MCP env/default | Optional | Summaries rely only on search snippets |
| `MCP_INDIAN_KANOON_FRAGMENT_MAX_CHARS` | Per-fragment text cap for normalized authority records | config_value | MCP `.env.example` | `1800` | MCP env/default | Optional | Authority artifacts become too large or too thin |
| `MCP_INDIAN_KANOON_DOCUMENT_HYDRATION_LIMIT` | Number of top-ranked authorities hydrated through the document endpoint for bounded excerpts | config_value | MCP `.env.example` | `3` | MCP env/default | Optional | Precedent synthesis relies only on snippets/fragments |
| `MCP_INDIAN_KANOON_DOCUMENT_HYDRATION_MAX_DOCSIZE_CHARS` | Maximum search-reported document size eligible for document endpoint hydration | config_value | MCP `.env.example` | `300000` | MCP env/default | Optional | Large judgments can slow authority search or bloat payloads |
| `MCP_INDIAN_KANOON_DOCUMENT_EXCERPT_MAX_CHARS` | Per-document excerpt cap for normalized authority records | config_value | MCP `.env.example` | `2600` | MCP env/default | Optional | Authority artifacts become too large or too thin |
| `MCP_INDIAN_KANOON_DOCUMENT_MAX_CITES` | Citation references requested from Indian Kanoon document endpoint | config_value | MCP `.env.example` | `10` | MCP env/default | Optional | Citation graph is sparse |
| `MCP_INDIAN_KANOON_DOCUMENT_MAX_CITED_BY` | Cited-by references requested from Indian Kanoon document endpoint | config_value | MCP `.env.example` | `10` | MCP env/default | Optional | Cited-by authority signal is sparse |

### Razorpay Live Go-Live Delta

Use this delta only after Razorpay KYC and bank settlement details are approved. The full execution runbook remains
`ominsights-docs/company/payments/RAZORPAY_KYC_DONE_EXECUTION_RUNBOOK.md`.

| Item | Production value/source | Required check |
|---|---|---|
| Live public key id | `RAZORPAY_KEY_ID=rzp_live_...` in the Business Service runtime, or a deployment-injected SSM value such as `/ominsights/prod/business-service/razorpay-key-id` | Confirm the checkout options returned by BS contain a `rzp_live_` key, never `rzp_test_`. |
| Live API secret | Store in Secrets Manager, recommended name `ominsights/prod/razorpay-key-secret`; set `RAZORPAY_KEY_SECRET_NAME` to that name | Never store the key secret in docs, frontend config, CDK defaults, shell history, or logs. |
| Live webhook secret | Store in Secrets Manager, recommended name `ominsights/prod/razorpay-webhook-secret`; set `RAZORPAY_WEBHOOK_SECRET_NAME` to that name | Must be separate from the API key secret and must match the Razorpay Dashboard webhook secret. |
| Live mode flag | `RAZORPAY_TEST_MODE=false` | Strict startup validation must fail if live key id, key secret, or webhook secret is missing. |
| Live webhook URL | `https://<production-api-domain>/v1/webhooks/razorpay` | Configure in Razorpay Live Mode, not Test Mode; enable `payment.captured` and `payment.failed`. |
| Post-KYC smoke test | Founder/internal business on production with the smallest acceptable live payment | Verify subscription active, payment record, invoice record, webhook event record, no duplicate invoice on replay, and Razorpay dashboard shows captured payment plus settlement path. |
| Rollback switch | Set checkout UI unavailable or restore `RAZORPAY_TEST_MODE=true` only in non-production/staging; do not mix live keys with test mode | If live smoke fails, disable upgrade CTA or remove live keys before letting users retry. |

## Context Engine Config

| Key/Variable | Purpose | Classification | Local Source | Local Value (or placeholder) | Prod Source | Required? | What Breaks If Missing |
|---|---|---|---|---|---|---|---|
| `ENVIRONMENT` | Runtime profile | config_value | `.env.example` | `local` | CE ECS env `prod` | Required | Startup auth/logging/CORS posture drift |
| `CE_API_KEY` | CE query endpoint key expected from BS | credential | `.env.example` | `<context-engine-api-key>` | `ominsights/prod/ce-api-key` | Required outside local/dev/test | CE refuses startup in strict envs |
| `MONGODB_URI` | MongoDB connection string | connection | `.env.example` | `<mongodb-uri>` | `ominsights/prod/mongodb-uri` ECS secret | Required when persistence used | Session summaries/eval events fail |
| `MONGODB_DATABASE` | CE database name | config_value | `.env.example` | `context-engine` | CE ECS env | Required | CE may write to wrong DB; guard rejects business DB |
| `BUSINESS_DATABASE` | Business DB name for guardrails/tests | config_value | `.env.example` | `business-service` | Default/env | Optional | Cross-DB guard can mis-detect |
| `REDIS_URL` | Redis/Valkey endpoint | connection | `.env.example` | empty or local Redis | SSM `/ominsights/prod/infra/redis-endpoint` -> `rediss://...` | Required for prod cache/session memory | Cache/session memory degrades or fails |
| `BUSINESS_SERVICE_URL` | BS internal/public URL for KB | service_url | `.env.example` | `http://localhost:8005` | API Gateway URL from SSM today | Required when KB enabled | KB loading fails |
| `INTERNAL_SERVICE_API_KEY` | CE -> BS internal key | credential | `.env.example` | `<internal-service-api-key>` | `ominsights/prod/internal-service-api-key` | Required when KB/turn signals enabled | BS rejects internal calls |
| `MCP_SERVER_URL` | MCP endpoint | service_url | `.env.example` | `http://127.0.0.1:8001/mcp` | `http://localhost:8001/mcp` ECS sidecar | Required | Tool execution/document search fails |
| `MCP_TRANSPORT` | MCP transport | config_value | `.env.example` | `http` | CE ECS env `http` | Required | MCP client cannot connect |
| `OPENAI_API_KEY` | OpenAI LLM key | credential | `.env.example` | `<openai-api-key>` | `ominsights/prod/openai-api-key` | Required when provider is OpenAI | LLM calls fail |
| `LLM_PROVIDER` | Primary synthesis provider | config_value | YAML/env | `openai` | SSM `/ominsights/prod/context-engine/llm-provider` | Required | Model routing fails |
| `CONTEXT_ENGINE_MODEL` | Primary OpenAI model | config_value | YAML/env | `gpt-4.1` | SSM `/ominsights/prod/context-engine/openai-model` | Required when OpenAI | Wrong model/cost/perf |
| `FAST_LLM_PROVIDER` / `FAST_LLM_MODEL` | Fast role provider/model | config_value | YAML/env | `openai` / `gpt-4o` | SSM/env as needed | Required for role override | Tool selection/rewrite path drift |
| `STRONG_LLM_PROVIDER` / `STRONG_LLM_MODEL` | Strong role provider/model | config_value | YAML/env | `openai` / `gpt-4.1` | SSM/env as needed | Optional | Premium path drift |
| `REFINEMENT_LLM_PROVIDER` / `REFINEMENT_LLM_MODEL` | KB refinement role | config_value | YAML/env | `openai` / `gpt-4o-mini` | SSM/env as needed | Required if refinement enabled | Pass 2 fails open |
| `SUMMARIZATION_LLM_PROVIDER` / `SUMMARIZATION_LLM_MODEL` | Memory summary role | config_value | YAML/env | `openai` / `gpt-4o-mini` | SSM/env as needed | Required for summaries | Session continuity degrades |
| `BEDROCK_MODEL_ID` / role Bedrock IDs | Bedrock model routing | config_value | YAML/env | placeholders | SSM `/ominsights/prod/context-engine/bedrock-model-id` | Required when provider is Bedrock | Bedrock calls fail |
| `BEDROCK_REGION` / role regions | Bedrock region | config_value | YAML/env | `ap-south-1` | CE ECS env/AWS region | Required when Bedrock | Bedrock client fails |
| `CORS_ALLOWED_ORIGINS` | Browser CORS origins | service_url | `.env.example` | local UI origins | CE ECS env empty | Required explicit if browser reaches CE | Browser calls blocked; fail-closed in prod |
| `CORS_ALLOWED_HEADERS` / `CORS_ALLOWED_METHODS` / `CORS_EXPOSE_HEADERS` | CORS policy details | config_value | `.env.example` | local-safe defaults | CE ECS env | Required | Browser/preflight behavior breaks |
| `ALLOW_LOCAL_LLM_PROVIDER_FOR_TESTS` | Local provider test escape hatch | config_value | `.env.example` | `false` | Not prod | Optional/test only | Local-provider tests fail |
| `ALLOW_CROSS_SERVICE_MONGO_DATABASE_FOR_TESTS` | Cross-DB test escape hatch | config_value | `.env.example` | `false` | Not prod | Optional/test only | Test fixtures blocked |
| `session_memory.*`, `memory.*`, `post_llm.*` | Session/memory/persistence tuning | config_value | `context_engine_config.yaml` | YAML defaults | Container config/env if overridden | Required | Memory quality, latency, or persistence drift |
| `grounding_guard.*` | Answer grounding observation guard | config_value | YAML | enabled observation/fail-open | YAML/env if later wired | Required for trust telemetry | Grounding metadata absent |
| `CE_SEMANTIC_GROUNDING_ENABLED` / `CE_SEMANTIC_GROUNDING_MODE` / `CE_SEMANTIC_GROUNDING_REQUIRE_POLICY_OPT_IN` | Optional async semantic grounding judge gate | config_value | YAML defaults, env override | disabled / `observe` / `true` | CE ECS env only when high-stakes telemetry is approved | Optional, disabled by default | Semantic judge telemetry remains off |
| `CE_SEMANTIC_GROUNDING_TIMEOUT_SECONDS` / `CE_SEMANTIC_GROUNDING_MAX_EVIDENCE_CHARS` / `CE_SEMANTIC_GROUNDING_MAX_ANSWER_CHARS` / `CE_SEMANTIC_GROUNDING_MAX_UNSUPPORTED_CLAIMS` | Semantic grounding judge cost and latency budgets | config_value | YAML defaults, env override | `3.0` / `12000` / `8000` / `8` | CE ECS env only when judge is enabled | Required if judge enabled | Eval cost, latency, or event size can drift |
| `kb.*` | KB loader URLs, key, budgets, limits | service_url/credential/config_value | YAML/env | local BS URL and empty key | CE ECS env/secrets | Required when KB enabled | KB context absent |
| `kb_refinement.*`, `context_needs.*`, `context_plan_refinement.*`, `context_loading.*`, `context_strategy.*` | Query planning/refinement feature flags and budgets | config_value | YAML | YAML defaults | YAML/env if overridden | Required | Query quality or cache trace drift |
| `mongo.session_checkpoint_collection_name` | CE session-memory checkpoint collection | config_value | YAML | `session_memory_checkpoints` | YAML/default | Required | Session checkpoints stored in wrong collection |
| `mcp.timeout`, `mcp.request_deadline_seconds` | MCP call budgets | config_value | YAML | `20` | YAML/default | Required | Query proxy timeout/cost drift |

## MCP Server Config

| Key/Variable | Purpose | Classification | Local Source | Local Value (or placeholder) | Prod Source | Required? | What Breaks If Missing |
|---|---|---|---|---|---|---|---|
| `ENVIRONMENT` | Runtime profile | config_value | `.env.example` | `local` | MCP ECS env `prod` | Required | Safety posture drift |
| `MCP_TRANSPORT` | HTTP transport | config_value | `.env.example` | `http` | ECS env `streamable-http` | Required | Server route mismatch |
| `MCP_PORT` | MCP port | config_value | `.env.example` | `8001` | ECS env `8001` | Required | Health checks/sidecar calls fail |
| `MONGODB_URI` | MongoDB connection string | connection | `.env.example` | `<mongodb-uri>` | `ominsights/prod/mongodb-uri` ECS secret | Required in strict envs | MCP startup fails |
| `MCP_MONGODB_DATABASE` | MCP catalog database | config_value | `.env.example` | `mcp-server` | YAML default/env | Required | Tool catalog can drift into BS DB |
| `BUSINESS_DATABASE` | Business DB read target | config_value | `.env.example` | `business-service` | Default/env | Required for document search | Document search cannot find chunks |
| `REDIS_URL` / `REDIS_HOST` / `REDIS_PORT` / `REDIS_TLS` | Registry/cache Redis endpoint | connection/config_value | `.env.example` | local Redis placeholders | `REDIS_URL=rediss://...` from CE stack | Optional but expected in prod | Registry cache degrades |
| `MCP_LLM_PROVIDER` | Template-tool provider | config_value | `.env.example` | `openai` | SSM `/ominsights/prod/context-engine/mcp-llm-provider` | Required | Template tools fail |
| `OPENAI_API_KEY` | OpenAI key for template tools/embeddings | credential | `.env.example` | `<openai-api-key>` | `ominsights/prod/openai-api-key` | Required when OpenAI | LLM/embedding calls fail |
| `MCP_OPENAI_MODEL` | OpenAI model for template tools | config_value | `.env.example` | `gpt-4o-mini` | SSM `/ominsights/prod/context-engine/mcp-openai-model` | Required when OpenAI | Template output/cost drift |
| `MCP_BEDROCK_MODEL` | Bedrock model for template tools | config_value | `.env.example` | Bedrock placeholder | Env/SSM if Bedrock | Required when Bedrock | Template tools fail |
| `AWS_REGION` | Bedrock region | config_value | `.env.example` | `ap-south-1` | ECS env | Required when Bedrock | Bedrock client fails |
| `EMBEDDING_PROVIDER` / `MCP_EMBEDDING_PROVIDER` | Query-time embedding provider | config_value | `.env.example` | `openai` | SSM `/ominsights/prod/context-engine/mcp-embedding-provider` | Required for vector search | Retrieval mismatch |
| `OPENAI_EMBEDDING_MODEL` / `EMBEDDING_MODEL_ID` | Query-time embedding model | config_value | `.env.example` | `text-embedding-3-small` | Env/default today | Required for OpenAI embeddings | Vector dimensions/model mismatch |
| `VECTOR_INDEX_NAME` | Atlas vector index name | config_value | `.env.example` | `vector_index` | Env/default today | Required | Vector search silently fails |
| `ALLOW_LOCAL_LLM_PROVIDER_FOR_TESTS` | Local-provider escape hatch | config_value | `.env.example` | `false` | Not prod | Optional/test only | Local provider tests fail |
| `llm.*`, `resolver.*`, `registry.*` YAML keys | LLM defaults, resolver limits, registry cache TTL | config_value | `mcp_server_config.yaml` | YAML defaults | YAML/env overrides | Required | Tool execution or registry cache drift |

## File Processing Config

| Key/Variable | Purpose | Classification | Local Source | Local Value (or placeholder) | Prod Source | Required? | What Breaks If Missing |
|---|---|---|---|---|---|---|---|
| `ENVIRONMENT` | Runtime profile | config_value | `.env.example` | `local` | Lambda env `prod` | Required | Validation/safety posture drift |
| `LOG_LEVEL` / `SERVICE_NAME` | Logging metadata | config_value | `.env.example` | `INFO` / `file-processing` | Env/default | Optional | Log attribution drift |
| `AWS_REGION` | AWS region | config_value | `.env.example` | `ap-south-1` | Lambda env/stack region | Required | AWS clients fail |
| `MONGODB_URI` / `MONGODB_SECRET_NAME` | MongoDB connection | connection/config_value | `.env.example` | `<mongodb-uri>` | `ominsights/prod/mongodb-uri` secret name | Required for processing | Metadata/chunk writes fail |
| `MONGODB_DATABASE` | Target product DB | config_value | `.env.example` | `business-service` | FP CDK env | Required | Chunks written to wrong DB |
| `FILE_STORAGE_TYPE` | Local vs S3 storage | config_value | `.env.example` | `local` | Lambda env/S3 config | Required | File reads/writes fail |
| `LOCAL_UPLOAD_DIR` | Local storage path | service_url | `.env.example` | `./uploads/documents` | Not prod | Required locally | Local uploads fail |
| `S3_DOCUMENTS_BUCKET` | Document bucket | service_url | `.env.example` | empty | SSM `/ominsights/prod/infra/documents-bucket-name` | Required in prod | File checks/artifact writes fail |
| `S3_VECTORS_BUCKET` / `S3_VECTORS_ENABLED` | Future S3 vectors path | service_url/config_value | `.env.example` | empty / `false` | Env when enabled | Optional/future | Future vector store unavailable |
| `WORKER_QUEUE_URL` | Router -> worker SQS URL | service_url | `.env.example` | empty | SSM `/ominsights/prod/infra/worker-queue-url` | Required for router | Jobs do not reach worker |
| `PARSER_PROVIDER` | Parser choice | config_value | `.env.example` | `basic_text` | FP CDK env `basic_text` | Required | Parser chosen by secret presence or fails |
| `LLAMAPARSE_API_KEY` / `LLAMAPARSE_SECRET_NAME` | LlamaParse credential | credential | `.env.example` | empty | Secrets Manager if parser enabled | Required only for `llamaparse` | LlamaParse mode fails |
| `LLAMAPARSE_TIMEOUT_SECONDS` | LlamaParse timeout | config_value | `.env.example` | `240` | FP CDK env | Required if parser enabled | Worker timeout/cost drift |
| `EMBEDDING_PROVIDER` | Stored document embedding provider | config_value | `.env.example` | `openai` | Prod-entry FP CDK env `bedrock` | Required | Retrieval provider mismatch |
| `REQUIRED_EMBEDDING_PROVIDER` | Fail-fast provider guard | config_value | `.env.example` | empty/local | Prod-entry FP CDK env `bedrock` | Required in prod | Silent embedding drift |
| `OPENAI_API_KEY` / `OPENAI_API_KEY_SECRET_NAME` | OpenAI embedding key | credential | `.env.example` | empty | `ominsights/prod/openai-api-key` secret name | Required when provider is OpenAI | Embedding writes fail |
| `OPENAI_EMBEDDING_MODEL` | OpenAI embedding model | config_value | `.env.example` | `text-embedding-3-small` | FP CDK keeps `text-embedding-3-small` for OpenAI fallback | Required when provider is OpenAI | Vector dimensions mismatch |
| `EMBEDDING_DIMENSIONS` | Embedding dimensions | config_value | `.env.example` | `1536` | Prod-entry FP CDK/SSM `1024` | Required | Vector index mismatch |
| `EMBEDDING_TIMEOUT_SECONDS` | Embedding timeout | config_value | `.env.example` | `60` | FP CDK env | Required | Worker timeout drift |
| `BEDROCK_MODEL_ID` / `BEDROCK_DIMENSIONS` | Bedrock embedding config | config_value | `.env.example` | Titan placeholder / `1024` | Prod-entry SSM/CDK Titan v2 / `1024` | Required when provider is Bedrock | Bedrock embedding fails |
| `document_worker_config.yaml` chunking/default_limits/lambda/logging | Worker tuning | config_value | YAML | YAML defaults | Docker image/YAML/env | Required | Processing throughput/limits drift |
| `document_router_config.yaml` queue/S3/Mongo/default limits | Router tuning | service_url/config_value | YAML | YAML/env defaults | Docker image/YAML/env | Required | Gate validation/forwarding fails |

## OmInsights UI Config

| Key/Variable | Purpose | Classification | Local Source | Local Value (or placeholder) | Prod Source | Required? | What Breaks If Missing |
|---|---|---|---|---|---|---|---|
| `production` | Build profile flag | config_value | `environment.ts` | `false` | `environment.prod.ts` true | Required | Wrong feature posture |
| `apiUrl` / `apiBaseUrl` | Business Service API base | service_url | `environment.ts` | `http://localhost:8005/v1` | API Gateway URL `/v1` | Required | UI cannot call backend |
| `features.analytics` | UI analytics feature | config_value | environment files | false local / true prod | Angular bundle | Optional | Feature visibility drift |
| `features.queryInterface` | Ask/query UI gate | config_value | environment files | true | Angular bundle | Required | Ask AI hidden |
| `features.customToolAuthoring` | UI custom-tool authoring gate | config_value | environment files | true local / false prod | Angular bundle | Required | UI can expose disabled backend feature |
| `features.toolRequests` | Tool request UI gate | config_value | environment files | true | Angular bundle | Optional | Tool request UI hidden |
| `timeouts.*` | UI HTTP timeouts | config_value | environment files | 30s/120s/60s | Angular bundle | Required | UX timeout drift |
| `pagination.*` | UI default page sizing | config_value | environment files | 10, 25, 50, 100 | Angular bundle | Optional | Table paging drift |
| `demoCredentials` | Removed local demo credential object | credential | none | not present | none | Must not exist | Credentials leak into browser bundle |

## Infrastructure And SSM

| Key/Variable | Purpose | Classification | Local Source | Local Value (or placeholder) | Prod Source | Required? | What Breaks If Missing |
|---|---|---|---|---|---|---|---|
| `/ominsights/prod/infra/vpc-id` | VPC lookup | config_value | CDK/SSM | n/a | SSM | Required | Stacks cannot synth/deploy |
| `/ominsights/prod/infra/private-subnet-ids` | Private subnet lookup | config_value | CDK/SSM | n/a | SSM | Required | Lambda/ECS network placement fails |
| `/ominsights/prod/infra/lambda-sg-id` / `/ecs-sg-id` / `/alb-sg-id` | Security groups | config_value | CDK/SSM | n/a | SSM | Required | Network wiring fails |
| `/ominsights/prod/infra/api-gateway-id` / `/api-gateway-url` / `/api-vpc-link-id` | API Gateway routing | service_url/config_value | CDK/SSM | n/a | SSM | Required | Public ingress and BS issuer drift |
| `/ominsights/prod/infra/alb-dns` / `/alb-listener-arn` | Internal ALB | service_url/config_value | CDK/SSM | n/a | SSM | Required | BS cannot reach CE/MCP |
| `/ominsights/prod/infra/cloudmap-namespace-id` | ECS service discovery | config_value | CDK/SSM | n/a | SSM | Required | CE/MCP discovery drift |
| `/ominsights/prod/infra/redis-endpoint` | ElastiCache endpoint | connection | CDK/SSM | n/a | SSM | Required for prod cache | Redis/session cache fails |
| `/ominsights/prod/infra/input-queue-url` / `input-queue-arn` | Upload input queue | service_url/config_value | CDK/SSM | n/a | SSM | Required | BS upload enqueue fails |
| `/ominsights/prod/infra/worker-queue-url` / `worker-queue-arn` | FP worker queue | service_url/config_value | CDK/SSM | n/a | SSM | Required | FP router cannot forward jobs |
| `/ominsights/prod/infra/documents-bucket-name` | Documents bucket | service_url | CDK/SSM | n/a | SSM | Required | BS/FP S3 access fails |
| `/ominsights/prod/context-engine/llm-provider` | CE provider | config_value | CDK/SSM | n/a | SSM | Required | CE model routing fails |
| `/ominsights/prod/context-engine/openai-model` | CE OpenAI model | config_value | CDK/SSM | n/a | SSM | Required for OpenAI | Model drift |
| `/ominsights/prod/context-engine/bedrock-model-id` | CE Bedrock model | config_value | CDK/SSM | n/a | SSM | Required for Bedrock | Model drift |
| `/ominsights/prod/context-engine/mcp-llm-provider` | MCP provider | config_value | CDK/SSM | n/a | SSM | Required | MCP template tools fail |
| `/ominsights/prod/context-engine/mcp-openai-model` | MCP OpenAI model | config_value | CDK/SSM | n/a | SSM | Required for OpenAI | MCP model drift |
| `/ominsights/prod/context-engine/mcp-embedding-provider` | MCP embedding provider | config_value | CDK/SSM | n/a | SSM | Required | Retrieval mismatch |
| `/ominsights/prod/file-processing/embedding-model-id` | FP embedding model | config_value | CDK/SSM | n/a | SSM | Required | Retrieval mismatch |
| `ominsights/prod/mongodb-uri` | Shared MongoDB URI | connection | none | `<mongodb-uri>` | Secrets Manager | Required | All stateful services fail |
| `ominsights/prod/jwt-secret` | BS JWT signing secret | signing_key | none | `<jwt-secret>` | Secrets Manager | Required | Auth fails |
| `ominsights/prod/openai-api-key` | OpenAI provider key | credential | none | `<openai-api-key>` | Secrets Manager | Required when OpenAI | CE/MCP/FP OpenAI calls fail |
| `ominsights/prod/llamaparse-api-key` | LlamaParse parser key | credential | none | `<llamaparse-api-key>` | Secrets Manager | Required only when parser enabled | LlamaParse parsing fails |
| `ominsights/prod/ce-api-key` | BS -> CE auth key | credential | none | `<context-engine-api-key>` | Secrets Manager | Required | CE rejects BS requests |
| `ominsights/prod/internal-service-api-key` | CE -> BS internal key | credential | none | `<internal-service-api-key>` | Secrets Manager | Required | BS rejects CE internal requests |
| `ominsights/prod/razorpay-key-secret` | Razorpay live API key secret | credential | none | `<razorpay-live-key-secret>` | Secrets Manager | Required when `RAZORPAY_TEST_MODE=false` | Live order creation fails |
| `ominsights/prod/razorpay-webhook-secret` | Razorpay live webhook HMAC secret | credential | none | `<razorpay-live-webhook-secret>` | Secrets Manager | Required when `RAZORPAY_TEST_MODE=false` | Live webhook verification fails |
| `ominsights/prod/legal/ecourts-india-api-token` | eCourts token | credential | none | `<ecourts-token>` | Secrets Manager | Required when proof enabled | eCourts proof fails |

## Webhook Secrets

| Provider | Secret | Source | Required? | Notes |
|---|---|---|---|---|
| Razorpay | `RAZORPAY_WEBHOOK_SECRET` / `RAZORPAY_WEBHOOK_SECRET_NAME` | Local env or Secrets Manager | Required when live money enabled | Must verify signatures before mutating subscription state |
| Future providers | `PROVIDER_WEBHOOK_SECRET` plus `PROVIDER_WEBHOOK_SECRET_NAME` | Secrets Manager | Required before provider launch | Follow `SECURITY_PATTERNS.md` |

## Feature Flags And Environment-Sensitive Behavior

| Flag | Owner | Local Default | Prod Source/Default | Effect |
|---|---|---|---|---|
| `CUSTOM_TOOL_AUTHORING_ENABLED` | BS/UI | BS examples false; UI local flag true for UX only | BS CDK false; UI prod false | Enables custom tool mutation surfaces; backend remains authoritative |
| `RAZORPAY_TEST_MODE` | BS | true | true unless live-money cutover | Switches payment mode and validation requirements |
| `prompt.domain_overlays.enabled` | CE | false | YAML/default | Enables explicit domain overlay prompts |
| `grounding_guard.enabled/mode/fail_open` | CE | true / observation / true | YAML/default | Adds answer grounding telemetry |
| `context_needs.cross_session.enabled` | CE | true | YAML/default | Enables cross-session context loading when needed |
| `context_strategy.apply_budgets` | CE | false | YAML/default | Keeps strategy budgets observational |
| `registry.enable_redis_cache` | MCP | true | YAML/default | Enables tool registry Redis cache |
| `PARSER_PROVIDER` | FP | `basic_text` in example | `basic_text` in CDK | Controls parser and data-exit posture |
| `REQUIRED_EMBEDDING_PROVIDER` | FP | openai | openai | Fails fast on provider mismatch |
| `S3_VECTORS_ENABLED` | FP | false | false unless future migration | Future vector store toggle |

## CORS Map

| Service | Local | Prod | Rule |
|---|---|---|---|
| OmInsights UI | Browser origin `http://localhost:4200` | CloudFront/custom domain | Static app, no server CORS |
| Business Service | `FRONTEND_URL` plus localhost/127.0.0.1 alias; wildcard only when no URL and local profile | Explicit `FRONTEND_URL` required by CDK/startup validation | No wildcard in strict environments |
| Context Engine | `CORS_ALLOWED_ORIGINS` local UI origins or local wildcard defaults | Empty origin list unless explicitly configured | Browser should not call CE directly |
| MCP Server | Not browser-facing | Not browser-facing | Sidecar/internal only |
| File Processing | Not browser-facing | Not browser-facing | Invoked via SQS/Lambda |

## Startup Validation Requirements

| Service | Must Validate Before Accepting Requests |
|---|---|
| Business Service | In `stage`/`prod`: MongoDB URI/secret, JWT signing material, `FRONTEND_URL`, `CONTEXT_ENGINE_URL`, CE API key, internal service API key, S3 bucket when `FILE_STORAGE_TYPE=s3`, Razorpay secrets when live mode is enabled, and legal provider token when Legal import/refresh is enabled |
| Context Engine | In non-local profiles: `CE_API_KEY`; CE DB must not be `business-service`; CORS/dev body logging must fail safe outside local/dev/test |
| MCP Server | In `stage`/`prod`: `MONGODB_URI`; `MCP_MONGODB_DATABASE` should remain `mcp-server`; local provider is forbidden outside local/dev/test unless explicit test override |
| File Processing | In non-local profiles: S3 documents bucket, worker queue URL for router, MongoDB URI/secret, provider alignment via `REQUIRED_EMBEDDING_PROVIDER`, OpenAI key when OpenAI embeddings are selected |
| OmInsights UI | Production bundle must contain no credentials, no CE API key, no demo credentials, and no direct CE URL |

## Rotation Notes

| Secret | Can Rotate Without Code Deploy? | Required Runtime Action |
|---|---|---|
| `ominsights/prod/mongodb-uri` | Yes, but containers/Lambda env must refresh | Restart ECS tasks; Lambda cold starts or redeploy/refresh |
| `ominsights/prod/jwt-secret` | Not safely without coordinated token invalidation | Redeploy/refresh BS and expect existing JWTs to fail unless dual-key support is added |
| `ominsights/prod/openai-api-key` | Yes | Restart CE/MCP ECS tasks; refresh FP Lambda containers |
| `ominsights/prod/ce-api-key` | Coordinated rotation required | Update secret, refresh BS and CE together; browser unaffected |
| `ominsights/prod/internal-service-api-key` | Coordinated rotation required | Update secret, refresh BS and CE together |
| Razorpay webhook secret | Yes with webhook provider update | Update provider dashboard and secret, refresh BS before accepting callbacks |
| eCourts/Indian Kanoon tokens | Yes | Update secret, refresh BS runtime before provider workflows use it |

## Audit Findings And Fix Status

| Finding | Classification | Status |
|---|---|---|
| Stale hidden infra runbook contained real MongoDB/OpenAI/LlamaParse/CE secret values | Hardcoded secrets in docs | Fixed: replaced with placeholders |
| Context Engine test docs contained real MongoDB URI | Hardcoded connection in docs | Fixed: replaced with `MONGODB_URI` placeholder |
| Old generated MCP logs contained MongoDB credentials | Secrets in logs | Fixed: generated log file removed; shared filters widened |
| Retired observability-vendor remnants existed in hidden docs, IDE dictionaries, caches, and CDK asset output | Stale artifacts | Fixed in source/docs; generated artifact files removed |
| Angular dev environment contained demo email/password | Secret in UI bundle | Fixed: demo login path and credentials removed from environment files and login component |
| Business Service allowed missing strict-env settings until first use | Missing startup validation | Fixed: strict profile validation added |
| Business Service JWT TTL settings existed but AuthService used hardcoded TTLs | Config-runtime drift | Fixed: AuthService now uses settings TTLs |
| MCP accepted `mongodb://localhost:27017` default even in prod-like profiles | Dangerous default | Fixed: strict profiles require `MONGODB_URI` |
| File Processing could inherit local Mongo/S3/OpenAI defaults if prod wiring was missing | Dangerous default / missing startup validation | Fixed: strict profile validation now requires Mongo, S3 bucket, and provider-specific embedding guardrails; OpenAI secret is required only when OpenAI embeddings are selected |
| CE dev body logging could run for non-prod profile names like staging | Secrets in logs risk | Fixed: body logging now local/dev/test only |
| MCP embedding/vector index config remains split across YAML/env/module constants | Config fragmentation | Recorded as fix-on-touch in CE/MCP playbook |
| BS -> MCP invalidation has no app-level auth header | Undocumented internal dependency | Documented here; future hardening should add internal auth if route becomes sensitive |
