# File Processing Local vs Production Environment Guide

Status: Current-runtime reference
Last verified: 2026-05-20
Audience: local developers, production deployers, future AI agents, maintainers debugging environment drift
Scope: File Processing trigger, gate, storage, parser, embeddings, chunk indexes, MongoDB, artifacts, networking, and observability

## How To Use This Document

Use this when answering one of these questions:

| Question | Start Here |
|----------|------------|
| "I am developing locally. What is real, what is stubbed, and what is bypassed?" | Sections 1-4 |
| "I am preparing for production. What changes and where is the switch?" | Sections 2, 5, 6, 9 |
| "It works locally but fails in prod. Where do the environments diverge?" | Sections 2, 7, 8 |

This is a reference doc, not a design doc. It documents what exists in code today. For the compact operating law, read [File Processing Playbook](../../.ai-playbooks/fp-playbook.md). For deploy execution, use [Document Processing PoA Production Readiness Runbook](./DOCUMENT_PROCESSING_POA_PROD_READINESS_RUNBOOK.md). For provider decisions, use [Document Processing Provider Alignment](./DOCUMENT_PROCESSING_PROVIDER_ALIGNMENT.md).

## 1. Environment Detection

| Concern | Current Runtime Truth |
|---------|-----------------------|
| Main switch | `ENVIRONMENT` environment variable |
| Worker detection | `file_processor/bootstrap/config.py` reads `ENVIRONMENT`; worker factories use that value when adapters are constructed |
| Local app override | `app.py` calls `os.environ.setdefault("ENVIRONMENT", "local")` before importing the worker container |
| Missing `ENVIRONMENT` outside `app.py` | Defaults to `dev`, not local. Worker composition uses S3Adapter, prod-style chunk-index list, and strict managed config validation |
| Decision timing | One-time per process/Lambda container import. Changing `ENVIRONMENT` after container import does not rebuild adapters |
| Correct local start | Run through `app.py`/`uvicorn` or `start_all.sh`, which sets `ENVIRONMENT=local` before FP imports the container |

The pipeline should not branch on environment. The switch belongs in DI/adapters:

- `file_processor/lambdas/worker/container.py` wires storage, parser, embedder, chunk indexes, and config validation through `bootstrap/` and `factories/`.
- `Business Service` chooses local HTTP vs production SQS in `document_processing_trigger.py`.
- Production Router/Gate runs through Lambda/SQS; local `/process` bypasses it, while local `/gate-check` dry-runs it.

## 2. Component Comparison

| Component | Local Behavior | Production Behavior | Switch Mechanism | Config / Env |
|-----------|----------------|---------------------|------------------|--------------|
| Trigger mechanism | BS starts a daemon thread and POSTs `http://localhost:8002/process` | BS sends SQS message to input queue | `settings.is_production` in BS | `ENVIRONMENT`, `DOCUMENT_PROCESSING_INPUT_QUEUE_URL` |
| Gate/Router | Default local `/process` bypasses Router/Gate; `/gate-check` dry-runs `DocumentGate` without status mutation | Router Lambda validates, marks `processing`, forwards to Worker FIFO queue | Local FastAPI route vs production SQS event source | `WORKER_QUEUE_URL`, router config |
| Worker entrypoint | FastAPI `app.py` wraps `WorkerService.process_record()` with fake SQS record | Worker Lambda handler processes SQS records | Local app vs Lambda handler | Lambda image command / uvicorn command |
| File storage adapter | `LocalStorageAdapter`; reads/writes local disk | Shared `S3Adapter`; reads/writes S3 | `factories/object_storage.py` + `ENVIRONMENT` | `ENVIRONMENT`, `LOCAL_UPLOAD_DIR`, `S3_DOCUMENTS_BUCKET` |
| Raw file location | Shared local upload root, normally `om-insights-business-service/uploads/documents`; raw keys live below `documents/{business_id}/{document_id}.{ext}` inside that root | S3 key `documents/{business_id}/{document_id}.{ext}` in documents bucket | BS `FILE_STORAGE_TYPE`; FP storage adapter | `FILE_STORAGE_TYPE`, `LOCAL_UPLOAD_DIR`, `S3_BUCKET_NAME`, `S3_DOCUMENTS_BUCKET` |
| Parser | `PARSER_PROVIDER=auto` can use LlamaParse if credentials exist, else BasicText | Current FP CDK pins `PARSER_PROVIDER=basic_text` and `ALLOWED_PARSER_PROVIDERS=basic_text` | `factories/parser.py` + `bootstrap/validation.py` | `PARSER_PROVIDER`, `ALLOWED_PARSER_PROVIDERS`, `LLAMAPARSE_API_KEY`, `LLAMAPARSE_SECRET_NAME`, `LLAMAPARSE_TIMEOUT_SECONDS` |
| Embedder | OpenAI by default; Bedrock possible through env/config | Prod-entry FP CDK pins Bedrock Titan v2 and required provider/model/dimension guardrails | `factories/embedder.py` + `bootstrap/validation.py` | `EMBEDDING_PROVIDER`, `REQUIRED_EMBEDDING_PROVIDER`, `REQUIRED_EMBEDDING_MODEL`, `REQUIRED_EMBEDDING_DIMENSIONS`, `OPENAI_EMBEDDING_MODEL`, `BEDROCK_MODEL_ID` |
| Chunk indexes | MongoDB only | MongoDB primary plus S3VectorsStore secondary/stub | `factories/chunk_indexes.py` + `ENVIRONMENT` | `ENVIRONMENT`, `S3_VECTORS_ENABLED`, `S3_VECTORS_BUCKET` |
| Primary retrieval store | MongoDB `document_chunks` | MongoDB `document_chunks` | `chunk_indexes[0]` list-order contract | Worker DI list order |
| S3 Vectors | Not registered locally | Registered after MongoDB; disabled/stubbed unless enabled | Non-local chunk-index creation | `S3_VECTORS_ENABLED=false` by default |
| MongoDB connection | `MONGODB_URI` or config default; local `mongodb://` stays non-TLS; `start_all.sh` sets `MONGODB_DATABASE=business-service` | `MONGODB_SECRET_NAME=ominsights/prod/mongodb-uri`, `MONGODB_DATABASE=business-service`; Atlas/SRV URIs use certifi-backed TLS | `factories/mongo.py` + `shared_layer.mongo_client_factory.create_mongo_client()` | `MONGODB_URI`, `MONGODB_SECRET_NAME`, `MONGODB_DATABASE` |
| Secrets | `.env.local`, shell env, or direct env vars | Secrets Manager secret names in Lambda env | `shared_layer.secrets.load_secret_value()`; BS stack env | `*_SECRET_NAME`, direct secret env vars locally |
| Config validation | Worker validation skipped when local mode is true | Worker validates S3 bucket, parser allowlist, embedding contract, and provider-specific settings | `bootstrap/validation.py` | `ENVIRONMENT`, `S3_DOCUMENTS_BUCKET`, `ALLOWED_PARSER_PROVIDERS`, `REQUIRED_EMBEDDING_*` |
| Embedding guardrail | YAML defaults empty; normally off | Prod-entry FP CDK sets required Bedrock provider/model/dimensions from SSM/runtime contract | Worker config overrides from env | `REQUIRED_EMBEDDING_PROVIDER`, `REQUIRED_EMBEDDING_MODEL`, `REQUIRED_EMBEDDING_DIMENSIONS` |
| Processed artifacts | Local disk under `processed/{business_id}/{document_id}/` below `LOCAL_UPLOAD_DIR` | S3 `extracted.md`, `metadata.json`, and default-mode `chunks.jsonl` under processed prefix | Same `put_object()` interface | Storage adapter |
| DLQ/alarms | Not applicable to local `/process`; local errors are HTTP/logs | Input/worker DLQs and DLQ alarms in shared infra | Shared SQS/CDK stacks | `OmInsightsMessagingStack`, `OmInsightsObservabilityStack` |
| Observability | Local FastAPI adds `DevLoggingMiddleware` when using `app.py`; multipart/binary/large request bodies are intentionally omitted | Lambda handlers use shared Lambda observer + structured logs to CloudWatch | Local app vs Lambda handlers | `LOG_LEVEL`; CloudWatch config |
| Network path | Browser/UI -> BS `:8005` -> FP `:8002` -> MongoDB public/dev URI -> local disk | BS Lambda -> SQS -> Router Lambda -> SQS FIFO -> Worker Lambda -> S3/MongoDB/provider APIs | Deployment topology, VPC, queue event sources | VPC, NAT/endpoints, Atlas peering, SSM |

## 3. Identical Across Environments

| Identical Contract | Details |
|--------------------|---------|
| Pipeline method | Both local and prod execute `DocumentProcessor.process()` through `WorkerService.process_record()` |
| Message model | `DocumentProcessingMessage` validates the processing payload in both flows |
| Chunking logic | `DocumentChunker` and its header/paragraph/recursive behavior are shared |
| Embedding validation | FP validates embedding count, non-empty vectors, and consistent dimensions before storage |
| Primary-store completion contract | Default-mode `completed` requires primary MongoDB chunk-index write and publish success |
| Knowledge Base behavior | `processing_mode=knowledge_base` skips chunking/embedding/chunk indexes and completes with zero chunks |
| Status semantics | `uploaded`, `processing`, `completed`, `failed` mean the same states; local usually skips the `processing` transition because the gate is bypassed |
| Chunk schema | MongoDB chunks use the same fields, including provider/model/dimensions metadata |
| Retry/error surface inside worker | Worker/pipeline classification is shared, though production SQS adds queue retry/DLQ behavior around it |

Default local upload flow is normally `uploaded -> completed` or `uploaded -> failed` because `/process` calls the Worker directly. Production is normally `uploaded -> processing -> completed` or `uploaded -> processing -> failed` because the Router/Gate mutates the document before Worker execution. Local `/gate-check` does not change status.

## 4. Local Development Setup

### 4.1 Prerequisites

| Requirement | Current Local Expectation |
|-------------|---------------------------|
| MongoDB | `MONGODB_URI` points to local/dev Atlas or local MongoDB |
| Database | `MONGODB_DATABASE=business-service` for current local harness |
| OpenAI | `OPENAI_API_KEY` when using default OpenAI embeddings |
| LlamaParse | `LLAMAPARSE_API_KEY` if using `PARSER_PROVIDER=auto` with managed parsing; `start_all.sh` currently requires it |
| Business Service | Runs on `http://localhost:8005` |
| File Processing | Runs on `http://localhost:8002` |
| Shared local storage | BS and FP must use the same `LOCAL_UPLOAD_DIR` |

### 4.2 Start FP Locally

Direct FP:

```bash
cd om-insights-file-processing
ENVIRONMENT=local \
MONGODB_DATABASE=business-service \
uvicorn app:app --port 8002 --reload
```

Full local harness:

```bash
cd /Users/yaswanthmuppala/Om_Projects
./start_all.sh
```

`start_all.sh` sets:

```bash
ENVIRONMENT=local
FILE_STORAGE_TYPE=local
LOCAL_UPLOAD_DIR=/Users/yaswanthmuppala/Om_Projects/om-insights-business-service/uploads/documents
MONGODB_DATABASE=business-service
```

### 4.3 Trigger Processing Locally

Normal local path:

```text
UI upload -> BS :8005 -> background POST to FP :8002/process
```

Direct local POST:

```bash
curl -X POST http://localhost:8002/process \
  -H 'Content-Type: application/json' \
  -d '{
    "document_id": "<document-id>",
    "user_id": "<user-id>",
    "business_id": "<business-id>",
    "filename": "sample.pdf",
    "mime_type": "application/pdf",
    "s3_bucket": "local",
    "s3_key": "documents/<business-id>/<document-id>.pdf",
    "file_size": 12345,
    "vertical": "all"
  }'
```

### 4.4 Exercise The Gate Locally

`/gate-check` runs production gate validation without forwarding to SQS and without marking the document `processing`.

```bash
curl -X POST http://localhost:8002/gate-check \
  -H 'Content-Type: application/json' \
  -d '{
    "document_id": "<document-id>",
    "user_id": "<user-id>",
    "business_id": "<business-id>",
    "filename": "sample.pdf",
    "mime_type": "application/pdf",
    "s3_bucket": "local",
    "s3_key": "documents/<business-id>/<document-id>.pdf",
    "file_size": 12345,
    "vertical": "all"
  }'
```

Use this before changing duplicate, file-size, storage-limit, file-existence, or rate-limit behavior.

### 4.5 Local File Layout

If using the default local harness:

```text
/Users/yaswanthmuppala/Om_Projects/om-insights-business-service/uploads/documents/
|-- documents/{business_id}/{document_id}.{ext}
`-- processed/{business_id}/{document_id}/
    |-- extracted.md
    |-- metadata.json
    `-- chunks.jsonl
```

### 4.6 Verify Chunks Were Written

Mongo shell shape:

```javascript
db.documents.findOne({ document_id: "<doc-id>" })
db.document_chunks.countDocuments({ document_id: "<doc-id>" })
db.document_chunks.find(
  { document_id: "<doc-id>" },
  { embedding: 0, content: 0 }
).limit(3)
```

Expected default-mode result:

- document status is `completed`
- document `chunks_count > 0`
- `document_chunks` count equals `chunks_count`
- chunks include `embedding_provider`, `embedding_model`, and `embedding_dimensions`

### 4.7 Common Local Issues

| Symptom | Likely Cause | Fix |
|---------|--------------|-----|
| `FP service not running - start it on port 8002` in BS logs | FP is not running or not on port 8002 | Start `uvicorn app:app --port 8002 --reload` |
| FP cannot find local file | BS and FP use different local upload directories | Set one absolute `LOCAL_UPLOAD_DIR` for both services |
| FP tries S3 locally | `ENVIRONMENT` was not local before worker factories constructed adapters, or BS `FILE_STORAGE_TYPE` is not local | Restart with `ENVIRONMENT=local` and `FILE_STORAGE_TYPE=local` |
| Gate check says `file_not_found_in_s3` locally | Local shim checks `LOCAL_UPLOAD_DIR/<s3_key>`, not real S3 | Confirm `s3_key` is `documents/{business_id}/{document_id}.{ext}` and that file exists under the shared local root |
| Local upload request hangs or logs file bytes | Old/shared dev logging captured multipart request bodies | Current shared middleware omits multipart, octet-stream, image, and large bodies; restart BS after shared-layer changes |
| OpenAI API key error | Default embedder is OpenAI | Set `OPENAI_API_KEY` or explicitly choose/configure another provider |
| LlamaParse selected without credentials | `PARSER_PROVIDER=llamaparse` but no key/secret | Set `LLAMAPARSE_API_KEY` or use `PARSER_PROVIDER=basic_text` |
| Legacy `.doc` upload is rejected | Current secure path supports PDF, DOCX, TXT only | Convert to DOCX/PDF or wire a capable parser before re-enabling `.doc` |
| Document remains `uploaded` locally | Local trigger thread failed or FP was down | Check BS logs, FP logs, and retry upload/direct POST |

## 5. What Must Change For Production

| Component | Production Value Today | Where Configured | If Misconfigured | Verify After Deploy |
|-----------|------------------------|------------------|------------------|---------------------|
| Trigger | BS sends SQS to document input queue | BS Lambda env `DOCUMENT_PROCESSING_INPUT_QUEUE_URL` | Upload succeeds/metadata may exist but processing is not queued, or BS returns trigger failure | SQS input queue receives message after upload |
| Router/Gate | Router Lambda active | FP CDK SQS event source on input queue | Gate never runs or messages stay in input queue | Router CloudWatch logs show gate pass/reject |
| Worker | Worker Lambda active | FP CDK SQS event source on worker FIFO queue | Messages stay in worker queue or DLQ | Worker CloudWatch logs show pipeline steps |
| Storage | S3 documents bucket | Shared storage stack SSM + FP CDK `S3_DOCUMENTS_BUCKET`; BS `S3_BUCKET_NAME` | Gate `head_object` fails or Worker cannot read raw file | S3 object exists and Worker can download |
| Parser | Current CDK pins `PARSER_PROVIDER=basic_text` and allowlist `basic_text` | FP CDK `common_env` | `auto` or `llamaparse` fails startup when prod allowlist forbids it | Worker logs selected parser |
| Embeddings | Prod-entry CDK pins `EMBEDDING_PROVIDER=bedrock`, required provider/model/dimensions, 1024 dims | FP CDK + Secrets Manager + SSM model/dimension params | Startup guard fails, or chunks are incompatible with MCP/vector index | Worker logs provider/model; sampled chunks have matching metadata |
| MongoDB | Production `business-service` DB from Secrets Manager | `MONGODB_SECRET_NAME`, `MONGODB_DATABASE` | Connect failure, wrong database, or mixed local/prod corpus | Lambda Mongo test and document/chunk queries hit prod cluster |
| Vector index | Atlas `vector_index` with current provider dimensions | MCP script `create_vector_index.py` run against prod DB | MCP vector search fails or silently falls back | Atlas index READY and MCP vector query returns uploaded doc |
| S3 Vectors | Secondary store registered; disabled/stubbed unless enabled | `S3_VECTORS_ENABLED`, `S3_VECTORS_BUCKET` | If enabled and broken, it logs as secondary failure; Mongo remains authoritative | Worker logs secondary behavior |
| Secrets | Secrets Manager real values, not placeholders | `OmInsightsSecrets-prod` plus manual overwrite | Cold start/API calls fail | Secret values are not `REPLACE_ME`; Lambda can read them |
| Network | Private subnets with required NAT/endpoints/Atlas route | Shared infra network/parkable stacks and Atlas peering | Lambda timeout or connection errors | Test Secrets, SQS, provider API, S3, Mongo from Lambda |
| DLQ/alarms | Input and worker DLQ alarms with subscriber | Shared observability stack | Failures pile up unseen | Alarm topic subscription confirmed |

For deployment order and full first-document gates, use the PoA runbook. This section explains the differences; the runbook is the execution checklist.

## 6. Switch Checklist

Use this as a quick local-to-prod readiness scan. The detailed runbook remains authoritative.

- [ ] Fresh M10+ Atlas production cluster exists and is not shared with local/dev.
- [ ] Atlas VPC peering/private network path is established, including route tables and access list.
- [ ] Production secrets exist in Secrets Manager and are not placeholders.
- [ ] S3 documents bucket exists from shared storage stack.
- [ ] SQS input queue, worker FIFO queue, and DLQs exist from shared messaging stack.
- [ ] Standard MongoDB indexes and `content_text_search` text index are created.
- [ ] Atlas Vector Search index `vector_index` exists with dimensions matching the production embedding provider.
- [ ] FP CDK env vars are set: `ENVIRONMENT`, `MONGODB_DATABASE`, `MONGODB_SECRET_NAME`, `S3_DOCUMENTS_BUCKET`, `EMBEDDING_PROVIDER`, `REQUIRED_EMBEDDING_PROVIDER`, `REQUIRED_EMBEDDING_MODEL`, `REQUIRED_EMBEDDING_DIMENSIONS`, `EMBEDDING_DIMENSIONS`, `PARSER_PROVIDER`, `ALLOWED_PARSER_PROVIDERS`.
- [ ] BS production env has `FILE_STORAGE_TYPE=s3`, `S3_BUCKET_NAME`, and `DOCUMENT_PROCESSING_INPUT_QUEUE_URL`.
- [ ] MCP query embedding provider/model/dimensions match FP and the vector index; MCP startup required-embedding env vars are set.
- [ ] NAT Gateway or VPC endpoints support the selected dependencies: SQS send, Secrets Manager, Bedrock, OpenAI/LlamaParse if used.
- [ ] Alarm topic has an email/Slack/operator subscriber.
- [ ] Smoke test passes: upload -> completed -> chunks exist -> MCP search works -> delete cleans up.

## 7. Network Topology

### Local

```text
Browser/UI :4200
    |
    v
Business Service :8005
    |
    | background HTTP POST
    v
File Processing FastAPI :8002
    |
    +--> MongoDB Atlas/dev URI over public network
    |
    +--> Local disk:
         om-insights-business-service/uploads/documents/
```

### Production

```text
Business Service Lambda
    |
    | SQS send
    v
Document Input Queue
    |
    v
Router Lambda in private subnets
    |
    | Gate: MongoDB + S3 head_object
    | SQS send
    v
Document Worker FIFO Queue
    |
    v
Worker Lambda in private subnets
    |
    +--> S3 documents bucket
    +--> MongoDB Atlas production cluster (VPC peered/private path)
    +--> Embedding provider (prod-entry CDK: Bedrock through VPC endpoint)
    +--> Secrets Manager (endpoint or NAT)
```

Network reminder:

- S3 uses the shared S3 Gateway endpoint.
- Secrets Manager and Bedrock endpoints are in `OmInsightsParkable-prod`.
- OpenAI and LlamaParse require NAT if deliberately enabled because they are public external APIs.
- Router Lambda SQS send requires NAT or an SQS VPC endpoint.

## 8. Debugging Environment Mismatches

| Symptom | Most Likely Divergence | First Checks |
|---------|------------------------|--------------|
| Works locally, fails in prod | Local disk vs S3, local env vs Secrets Manager, public dev Mongo vs private prod Mongo, or missing NAT/endpoints | Check Worker/Router CloudWatch logs, S3 bucket/key, Secrets Manager access, Atlas route |
| Prod processes but chunks are not searchable | Wrong vector index dimensions, missing `vector_index`, MCP query provider mismatch, or vector search falling back | Check chunk metadata, Atlas index status, MCP env, MCP logs |
| Prod gate rejects everything | S3 `head_object` fails, bucket/key mismatch, IAM permission, wrong `s3_bucket` in message | Check Router logs reason, S3 object path, BS storage key |
| Lambda times out | VPC cold start plus no NAT/endpoints for provider/SQS/Secrets, parser timeout, external API stall | Check duration, last log line, subnet route, provider timeout envs |
| Document stuck in `uploaded` | BS did not queue SQS, input queue/DLQ issue, Router not consuming | Check BS trigger logs, input queue depth, input DLQ |
| Document stuck in `processing` | Worker failed repeatedly, worker DLQ, Lambda timeout, or no operator recovery yet | Check worker queue/DLQ and Worker logs |
| Local `/gate-check` passes but `/process` fails | Gate only validates; worker parser/embedder/storage may still fail | Check FP logs after `/process` |
| Local `/process` works but prod gate fails | Local `/process` bypasses gate; prod verifies S3 object and limits first | Use `/gate-check` locally with matching payload |
| Local uses LlamaParse, prod output differs | Current prod parser is `basic_text`, local `auto` may select LlamaParse | Compare `PARSER_PROVIDER` and parser logs |
| Local chunks searchable but prod vector search fails | Local can fall back to text/regex; prod vector index/provider may be wrong | Confirm vector result source, not just any search result |

## 9. Environment Variables Reference

| Variable | Local Default / Source | Production Value / Source | Controls | What Breaks If Wrong |
|----------|------------------------|---------------------------|----------|----------------------|
| `ENVIRONMENT` | `local` from `app.py` or `start_all.sh`; missing outside app defaults to `dev` | `prod` in FP/BS CDK | Local vs managed adapter behavior | Wrong storage adapter, validation mode, trigger path |
| `FILE_STORAGE_TYPE` | `local` from `start_all.sh` | `s3` in BS CDK | BS upload storage target | BS writes to wrong place; FP cannot find raw file |
| `LOCAL_UPLOAD_DIR` | Absolute path from `start_all.sh` | Not used | Local raw/processed artifact root | Local file-not-found between BS and FP |
| `MONGODB_URI` | Required by local harness or direct env | Usually read via `MONGODB_SECRET_NAME` | MongoDB connection | Wrong corpus, connect failure, mixed env data |
| `MONGODB_SECRET_NAME` | Optional | `ominsights/prod/mongodb-uri` in FP/BS CDK | Secret-backed Mongo URI | Lambda cannot read DB URI |
| `MONGODB_DATABASE` | `business-service` from `start_all.sh` | `business-service` in FP/BS CDK | Database name for documents/chunks | Writes or reads wrong database |
| `S3_DOCUMENTS_BUCKET` | Optional; ignored by local adapter | SSM documents bucket name in FP CDK | FP S3 bucket | Worker/gate uses wrong bucket |
| `S3_BUCKET_NAME` | Optional in BS; local not used when `FILE_STORAGE_TYPE=local` | Documents bucket in BS CDK | BS S3 bucket and FP message bucket | Router/Worker cannot find object |
| `AWS_REGION` | Defaults `ap-south-1` in configs/clients | CDK region, normally `ap-south-1` | AWS clients | Secrets/SQS/Bedrock calls target wrong region |
| `DOCUMENT_PROCESSING_INPUT_QUEUE_URL` | Not used locally | BS CDK input queue URL | BS production trigger | Upload cannot queue processing |
| `WORKER_QUEUE_URL` | Not used by local `/process` | FP Router Lambda env | Router -> Worker forwarding | Router validation passes but cannot forward |
| `PARSER_PROVIDER` | `auto` by YAML; may select LlamaParse if credentials exist | Current FP CDK `basic_text` | Parser selection | Unsupported provider fails; auto may use unapproved parser |
| `ALLOWED_PARSER_PROVIDERS` | Empty by YAML default | Current FP CDK `basic_text` | Production parser allowlist | Accidental LlamaParse/auto selection can send legal docs outside approved boundary |
| `LLAMAPARSE_API_KEY` | Required by `start_all.sh`; used by `auto`/`llamaparse` | Should not affect prod if `PARSER_PROVIDER=basic_text` | LlamaParse credentials | Missing key fails if parser explicitly `llamaparse` |
| `LLAMAPARSE_SECRET_NAME` | Optional | Available only if deliberately configured | LlamaParse secret lookup | Presence with `auto` could select LlamaParse |
| `LLAMAPARSE_TIMEOUT_SECONDS` | YAML default `240` | FP CDK `240` | Managed parser timeout | Parser can consume Lambda budget if too high |
| `EMBEDDING_PROVIDER` | YAML default `openai` | Prod-entry FP CDK `bedrock` | OpenAI vs Bedrock adapter | Stored vectors incompatible with MCP/index if wrong |
| `REQUIRED_EMBEDDING_PROVIDER` | Empty by YAML default | Prod-entry FP CDK `bedrock` | Startup fail-fast provider contract | Missing guard permits accidental provider drift |
| `REQUIRED_EMBEDDING_MODEL` | Empty by YAML default | SSM `/ominsights/prod/file-processing/embedding-model-id` | Startup fail-fast model contract | Correct provider but wrong model silently breaks retrieval quality |
| `REQUIRED_EMBEDDING_DIMENSIONS` | `0` by YAML default | SSM `/ominsights/prod/file-processing/embedding-dimensions` | Startup fail-fast dimension contract | Atlas vector index and stored/query vectors can mismatch |
| `OPENAI_API_KEY` | Required for OpenAI local | Not set by current FP CDK; configure only if production deliberately chooses OpenAI | OpenAI embedder auth | Embedding fails when OpenAI is selected |
| `OPENAI_API_KEY_SECRET_NAME` | Optional | Not set by current FP CDK; configure only if production deliberately chooses OpenAI | Secret-backed OpenAI key | Required only if production deliberately chooses OpenAI |
| `OPENAI_EMBEDDING_MODEL` | YAML default `text-embedding-3-small` | Not set by current FP CDK; local/default only unless OpenAI is approved for prod | OpenAI embedding model | MCP mismatch if OpenAI is deliberately selected |
| `OPENAI_EMBEDDING_BATCH_SIZE` | YAML default `128` | Optional prod override if OpenAI is deliberately selected | OpenAI request batching | Large documents can exceed provider per-request token caps if too high |
| `EMBEDDING_DIMENSIONS` | YAML default `1536` | Prod-entry FP CDK/SSM `1024` | Stored metadata and provider/index alignment | Atlas vector index dimension mismatch |
| `EMBEDDING_TIMEOUT_SECONDS` | YAML default `60` | FP CDK `60` | Embedding provider timeout | Embedding call may hang too long or timeout too aggressively |
| `BEDROCK_MODEL_ID` | YAML default Titan v2 | Prod-entry SSM `/ominsights/prod/file-processing/embedding-model-id` | Bedrock embedding model | Bedrock provider fails or mismatches MCP |
| `BEDROCK_DIMENSIONS` | YAML default `1024` | Prod-entry SSM `/ominsights/prod/file-processing/embedding-dimensions` | Bedrock dimensions | Atlas index mismatch |
| `MONGODB_CHUNK_INSERT_BATCH_SIZE` | YAML default `100` | Optional prod override after measuring Atlas write latency | Mongo chunk insert staging batch size | Too large can strain Mongo; too small can slow large documents |
| `S3_VECTORS_ENABLED` | YAML default `false` | Not set by current FP CDK, so false | Secondary S3VectorsStore behavior | If unexpectedly true and misconfigured, secondary failures log; Mongo remains primary |
| `S3_VECTORS_BUCKET` | YAML default `ominsights-vectors` | Optional prod env | S3 Vectors bucket | Secondary S3 Vectors path fails if enabled |
| `LOG_LEVEL` | YAML default `INFO` | Env/config selected | Logging verbosity | Harder debugging or noisy logs |
| `MCP_EMBEDDING_PROVIDER` | MCP/local config, not FP | Must match FP provider for retrieval | MCP query-time embedding provider | Prod chunks exist but vector search quality breaks |
| `MCP_EMBEDDING_DIMENSIONS` | MCP/index script override | Must match vector index and FP chunks | Vector-index script/MCP alignment | Wrong index dimensions or query mismatch |
| `MCP_REQUIRED_EMBEDDING_PROVIDER` / `REQUIRED_EMBEDDING_PROVIDER` | Usually unset locally | Must match FP/corpus provider | MCP startup guard | MCP starts with query provider drift |
| `MCP_REQUIRED_EMBEDDING_MODEL` / `REQUIRED_EMBEDDING_MODEL` | Usually unset locally | Must match FP/corpus model | MCP startup guard | MCP starts with query model drift |
| `MCP_REQUIRED_EMBEDDING_DIMENSIONS` / `REQUIRED_EMBEDDING_DIMENSIONS` | Usually unset locally | Must match FP/corpus dimensions | MCP startup guard | MCP starts with vector dimension drift |

## 10. Changelog

| Date | What | Why |
|------|------|-----|
| 2026-05-07 | Created local-vs-production FP environment guide | Future developers and agents needed one concise map of adapter swaps, env vars, local bypasses, production gates, and environment mismatch debugging without duplicating the PoA deploy runbook |
| 2026-05-12 | Linked FP playbook and clarified parser/provider boundary | The playbook now owns operating law; this guide remains the environment map for local convenience versus production legal-data guardrails |
| 2026-05-12 | Updated prod guardrails and artifact truth | Parser allowlist, FP/MCP embedding contract envs, default-mode `chunks.jsonl`, and SSM-backed embedding dimensions are now live implementation details. |
| 2026-05-12 | Aligned production-entry embedding posture | Local remains OpenAI-friendly for test data; prod-entry CDK/SSM now pins Bedrock Titan 1024d before the first real corpus to avoid reindex cost. |
| 2026-05-20 | Updated Lambda composition and runtime dependency split | Active handlers now live under `file_processor/lambdas/*`, containers use bootstrap/factories, shared Lambda runtime helpers are used, and Docker installs `requirements-runtime.txt` instead of local/dev dependencies. |
| 2026-05-12 | Added live E2E environment lessons | Documents exact local raw path mapping, upload-body logging safety, OpenAI batching, and Mongo chunk staging knobs found during live BS/FP/Mongo validation. |
| 2026-05-21 | Updated FP service-split paths | Local/prod behavior is unchanged, but storage/chunk-index provider paths now map to `adapters/`, `repositories/`, `contracts/`, and focused processing collaborators. |
