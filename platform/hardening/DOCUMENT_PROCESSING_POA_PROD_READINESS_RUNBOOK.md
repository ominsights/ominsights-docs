# Document Processing PoA Production Readiness Runbook

Status: Production deployment readiness contract for the first real document
Last updated: 2026-05-12
Audience: founder, infra owner, future AI agents, release reviewers
Scope: OmInsights document upload, File Processing, MongoDB retrieval corpus, MCP search, and production infra gates

This document is the operational bridge between the document-processing feature docs and a real PoA production deploy. It does not replace the feature requirements or provider alignment docs. It extracts the critical deployment gates that must be true before the first real legal document enters production.

Primary references:

- [Document Processing End-to-End Requirements](../features/DOCUMENT_PROCESSING_END_TO_END_REQUIREMENTS.md)
- [Document Processing Provider Alignment](../features/DOCUMENT_PROCESSING_PROVIDER_ALIGNMENT.md)
- [Document Processing MVP Hardening Design](../features/DOCUMENT_PROCESSING_MVP_HARDENING_DESIGN.md)
- [File Processing Current State](../../om-insights-file-processing/FILE_PROCESSING_CURRENT_STATE.md)
- [Beta Readiness Prep Checklist](./BETA_READINESS_PREP_CHECKLIST.md)

## 1. Executive Decision

The code path is close to PoA-ready. The remaining gate is the deployment contract:

```text
Fresh production database + correct vector index + private network path + secrets + queues + alarms + smoke proof.
```

Do not open real-document production usage until Tier 1 is complete and the PoA smoke test passes.

## 2. Non-Negotiable Alignment

| Rule | Production Meaning |
|------|--------------------|
| BS owns the user-facing document lifecycle | UI calls BS; BS stores metadata/raw files and triggers FP; UI never calls FP |
| FP is a worker, not a public upload API | Router validates; Worker parses/chunks/embeds/stores; no user auth surface in FP |
| MongoDB is the current retrieval corpus | MCP reads `business-service.document_chunks`; S3 Vectors is not primary today |
| `completed` must mean retrieval-ready for default mode | MongoDB primary chunk write is fatal; secondary vector stores are non-fatal |
| `knowledge_base` mode is different | It intentionally completes with `chunks_count=0` after parsed reference text is stored |
| Embedding provider changes are cross-service changes | FP writes vectors; MCP embeds queries. Provider/model/dimensions must match |
| Prod corpus starts clean | Do not migrate local/M0/demo chunks into production |
| Real legal documents should not leave the approved boundary | Prod parser/provider decisions must be explicit; no accidental LlamaParse due to a secret being present |

## 3. Production Provider Posture

PoA production is configured for the Bedrock-first no-reindex path:

| Area | Current Code Support |
|------|----------------------|
| FP local/default embedding | OpenAI `text-embedding-3-small`, 1536 dimensions for local/dev test data |
| FP prod-entry embedding | Bedrock Titan v2 `amazon.titan-embed-text-v2:0`, 1024 dimensions from shared SSM parameters |
| FP prod embedding guardrail | FP CDK sets `REQUIRED_EMBEDDING_PROVIDER`, `REQUIRED_EMBEDDING_MODEL`, and `REQUIRED_EMBEDDING_DIMENSIONS` from shared SSM parameters |
| FP prod parser default | `PARSER_PROVIDER=basic_text` and `ALLOWED_PARSER_PROVIDERS=basic_text` in FP CDK |
| MCP local/default embedding | OpenAI `text-embedding-3-small` unless env overrides it |
| MCP prod-entry embedding | Bedrock Titan v2 via CE/MCP CDK env from the same shared SSM parameters |
| MCP prod embedding guardrail | CE/MCP CDK sets required provider/model/dimensions from the same shared file-processing SSM parameters |
| Vector index name | `vector_index` |

For PoA production, create a fresh 1024-dimensional Atlas Vector Search index and keep FP and MCP Bedrock-aligned before the first real document.

Do not upload real production documents with OpenAI and plan to switch later without a reindex event. If leadership deliberately changes the first-real-data provider back to OpenAI, update FP, MCP, shared SSM parameters, and Atlas `vector_index` dimensions together before any real document is uploaded.

## 4. Tier 1 Gates Before First Real Document

| Gate | Owner | Current Code Support | Required PoA Action | Evidence |
|------|-------|----------------------|---------------------|----------|
| Fresh production MongoDB | Infra | Code reads `MONGODB_URI` / `ominsights/prod/mongodb-uri` | Create M10+ Atlas production cluster; no local/M0 data migration | Atlas cluster URL, tier, region, backup status |
| Mongo private network path | Infra | Lambdas run in VPC private subnets | Configure Atlas VPC peering and route tables, or approved private endpoint strategy | Lambda test can connect to Atlas without public `0.0.0.0/0` |
| Lambda outbound dependencies | Infra | Network stack has S3 endpoint; Parkable stack owns NAT, Secrets Manager endpoint, Bedrock endpoint | Keep Parkable stack active for NAT/endpoints, or add required endpoints elsewhere | Router can send SQS; Worker can read Secrets Manager and call provider |
| Standard and text indexes | BS + Infra | `om-insights-business-service/scripts/setup_mongodb_indexes.py` creates document and chunk indexes | Run setup script against production database | `document_chunks` has `content_text_search` text index |
| Vector search index | MCP + Infra | `om-insights-mcp-servers/scripts/create_vector_index.py` is provider/dimension aware | Run against production cluster with final provider dimensions | Atlas Search index `vector_index` is READY |
| S3 documents bucket | Infra | Storage stack creates `ominsights-documents-prod`, versioned, encrypted, public blocked | Deploy storage stack and verify bucket | SSM `/ominsights/prod/infra/documents-bucket-name` exists |
| SQS queues and DLQs | Infra | Messaging stack creates input queue, worker FIFO queue, DLQs | Deploy messaging stack before FP | SSM queue URLs/ARNs exist; DLQs attached |
| Legal order PDF queue | BS + Infra | Business Service CDK creates a dedicated FIFO queue and worker Lambda for provider court-order PDF downloads | Deploy BS stack with `LEGAL_ORDER_PDF_DOWNLOAD_QUEUE_URL` set from the created queue | Imported eCourts orders move from `pending/downloading` to linked PDF documents without request-thread work |
| SQS visibility timeout | Infra | Prod config sets input 180s, worker 1800s; FP Worker Lambda timeout is 900s | Verify queue attributes after deploy | Worker `VisibilityTimeout >= 900`, expected `1800` |
| Secrets | Infra + Ops | Secrets stack creates placeholders only | Overwrite placeholders with real values before service deploy | Secrets are not `REPLACE_ME` |
| Alarm subscriber | Ops | Observability stack requires `alarm_email` for prod unless explicitly bypassed with `allow_missing_alarm_subscriber=true` | Deploy with subscriber or consciously override only for non-user test stacks | Confirm SNS subscription and email confirmation |
| Shared package version | FP + Shared | FP Docker runtime pins `ominsights-shared==0.6.4` for shared Lambda/SQS/secrets/Mongo primitives | Publish `ominsights-shared` 0.6.4 to CodeArtifact or set `OMINSIGHTS_SHARED_VERSION` to an already-published compatible version before deploy | Docker build prints shared package summary and Lambda imports succeed |
| FP service stack | FP + Infra | FP CDK consumes shared SSM params and deploys Router/Worker/Reindex Docker Lambdas | Deploy after shared infra and secrets exist | Lambdas have env vars and event sources |
| BS trigger config | BS + Infra | BS sends SQS only when `settings.is_production` and queue URL exists | Set `DOCUMENT_PROCESSING_INPUT_QUEUE_URL` from shared SSM/export | Upload route queues a message |
| MCP embedding match | MCP + Infra | MCP startup guard validates required provider/model/dimensions when configured | Set MCP required provider/model/dims to match FP and vector index | MCP query embedding dimensions match stored chunks |
| `.doc` acceptance truth | BS + FP + UI | BS/UI reject legacy `.doc`; current accepted formats are PDF, DOCX, and TXT | Keep rejection unless a capable secure parser is wired and tested | Upload contract and parser behavior match |
| In-flight, staged-publish, and failed-processing cleanup | FP + BS | Worker checks document ownership/existence before store/reference/status writes, stages chunks outside tenant query scope, publishes only after reference artifacts, fails closed on primary publish-count mismatch, and rolls back vectors/reference files if deletion or any pre-completion failure happens after writes | Run multi-chunk upload, delete-during-processing, publish-count mismatch, and reference-write-failure proofs before real legal users | Uploaded/failed/deleted documents cannot leave searchable chunks behind |
| S3 delete/retention semantics | Infra + BS + FP | BS user delete purges current and noncurrent S3 versions for raw files and processed prefixes and fails closed if purge fails; FP rollback can purge processed reference versions | Decide lifecycle/audit/KMS policy separately before long-lived prod | Delete and rollback proofs cover current objects and versioned/noncurrent artifacts |
| Chunk DR artifact | FP + Infra | Default-mode FP writes `chunks.jsonl` with chunk text/provenance/vectors under the processed prefix | Verify it is written and deleted with the document | Same-contract Mongo chunk restore does not require re-embedding |
| Synthetic upload-search-delete | Release owner | Code supports upload, status, chunks, search, delete cleanup | Run full smoke test before users | Test document completed, searchable, and fully deleted |

Tier 1 is not optional. If any item is not done, the system may still deploy, but it is not ready for the first real document.

## 5. Tier 2 Gates Before Beta Users

| Gate | Why | Lean Owner |
|------|-----|------------|
| Scheduled upload/search/delete canary | Manual script exists; schedule only after real usage begins | Ops |
| Stuck-processing runbook/query | DLQ messages can leave docs in `uploaded` or `processing` until operator recovery | BS + FP |
| CloudWatch FP dashboard panels | Lambda duration, errors, throttles, DLQ depth, and concurrency need one screen | Infra |
| S3 lifecycle policy | Raw and processed files should not accumulate cost forever | Infra |
| Least-privilege IAM tightening | Current FP Lambda policies are broad for S3/secrets/Bedrock; acceptable for early wiring but should narrow before wider production exposure | Infra + FP |
| Atlas connection monitoring | Lambda concurrency is safe now, but production should watch `connections.current` | Ops |
| Restore drill for `chunks.jsonl` | The artifact exists; restoration should be rehearsed before higher-scale usage | FP + Infra |

## 6. Tier 3 Deferred Until Measured Need

| Work | Defer Until |
|------|-------------|
| Presigned S3 upload | Beta evidence shows real files exceed the current upload limit |
| Processing latency custom metrics | First 100 real documents provide baseline volumes |
| Embedding cost dashboard | First month of real usage |
| Reindex trigger | Before any provider/model/chunking migration |
| Queue sharding beyond `business_id` | Same-business bulk uploads become user-visible lag |
| Atlas Search `$search` index | MCP actually uses Atlas `$search`; current MCP uses `$vectorSearch`, Mongo `$text`, regex fallback, overview |
| Images/PPTX/XLSX support | Beta evidence shows real users need those formats and scan/parser decisions are approved |
| Malware scan/quarantine infra | Before broader Office/image uploads; current narrow format set does not require pre-building it |
| Contextual retrieval v2 | Retrieval eval shows context-related misses after baseline search is trusted |

## 7. Deployment Order

Use this order so service stacks do not read missing SSM parameters or missing secrets.

```text
1. Create Atlas M10+ production cluster
2. Configure Atlas network access and AWS routing
3. Deploy shared network/storage/parkable/messaging/secrets/observability
4. Overwrite Secrets Manager placeholders
5. Run MongoDB standard/text index setup
6. Run Atlas Vector Search index setup
7. Deploy MCP/CE with embedding config aligned to FP
8. Deploy File Processing
9. Deploy Business Service with queue URL
10. Deploy or point UI to production BS
11. Run synthetic upload-search-delete smoke test
12. Run synthetic CNR import with one order PDF and verify the Legal Order PDF worker links exactly one document to the matter project
13. Run `.doc` rejection proof
14. Run delete-during-processing proof before real legal documents
15. Only then allow real PoA users
```

Current shared infra stack names:

| Stack | Purpose |
|-------|---------|
| `OmInsightsNetwork-prod` | VPC, subnets, security groups, S3 gateway endpoint |
| `OmInsightsStorage-prod` | documents/assets S3 buckets |
| `OmInsightsParkable-prod` | NAT Gateway, internal ALB, Secrets Manager endpoint, Bedrock runtime endpoint, Redis |
| `OmInsightsMessaging-prod` | document input queue, worker FIFO queue, DLQs |
| `OmInsightsObservability-prod` | alarm topic, Bedrock spend alarm, DLQ alarms, overview dashboard |
| `OmInsightsSecrets-prod` | placeholder secrets and SSM model/provider parameters |
| `OmInsightsFileProcessingStack` | FP Router, Worker, Reindex Docker Lambdas |

Example shared infra deploy shape:

```bash
cd om-insights-infra
cdk deploy OmInsightsNetwork-prod OmInsightsStorage-prod OmInsightsParkable-prod \
  OmInsightsMessaging-prod OmInsightsSecrets-prod OmInsightsObservability-prod \
  --context env=prod --context alarm_email=<operator-email>
```

Example FP deploy shape:

```bash
cd om-insights-file-processing/infra
cdk deploy OmInsightsFileProcessingStack
```

Do not treat these commands as final production credentials instructions. Secrets must be written through approved secure workflows, never pasted into docs.

## 8. MongoDB Index Setup

### 8.1 Standard and Text Indexes

Run the Business Service index script against the production database after the production `MONGODB_URI` is set.

```bash
cd om-insights-business-service
MONGODB_URI=<prod-uri-from-secret> \
MONGODB_DATABASE=business-service \
python -m scripts.setup_mongodb_indexes
```

The script currently creates, among many other service indexes:

| Collection | Index |
|------------|-------|
| `documents` | `document_id` unique |
| `documents` | `business_id`, `processing_status`, `business_id + created_at` |
| `document_chunks` | `business_id` |
| `document_chunks` | `document_id` |
| `document_chunks` | `business_id + document_id + chunk_index` |
| `document_chunks` | text index `content_text_search` on `content`, `document_filename`, `heading` |

### 8.2 Vector Search Index

Run the MCP vector-index script against the same production database. The index name must remain `vector_index` unless MCP code changes.

Bedrock-first production path:

```bash
cd om-insights-mcp-servers
MONGODB_URI=<prod-uri-from-secret> \
BUSINESS_DATABASE=business-service \
EMBEDDING_PROVIDER=bedrock \
BEDROCK_DIMENSIONS=1024 \
VECTOR_INDEX_NAME=vector_index \
python -m scripts.create_vector_index
```

OpenAI remains valid for local/dev and would require an explicit first-real-data decision reversal:

```bash
cd om-insights-mcp-servers
MONGODB_URI=<prod-uri-from-secret> \
BUSINESS_DATABASE=business-service \
EMBEDDING_PROVIDER=openai \
EMBEDDING_DIMENSIONS=1536 \
VECTOR_INDEX_NAME=vector_index \
python -m scripts.create_vector_index
```

Acceptance:

- Atlas index name is `vector_index`.
- `numDimensions` equals the production embedding model dimensions.
- Filter fields include `business_id`, `document_id`, `embedding_provider`, and `embedding_model`.
- Index status is READY before the first real upload.

## 9. Secrets and SSM Contract

`OmInsightsSecrets-prod` creates placeholders. Placeholders are not usable production secrets.

| Name | Required For |
|------|--------------|
| `ominsights/prod/mongodb-uri` | BS, FP, MCP, CE database access |
| `ominsights/prod/openai-api-key` | Required only when OpenAI is the approved prod embedding/provider path |
| `ominsights/prod/llamaparse-api-key` | Do not use for real legal prod unless explicitly approved |
| `ominsights/prod/jwt-secret` | BS auth |
| `ominsights/prod/ce-api-key` | BS to CE auth if configured |
| `/ominsights/prod/file-processing/embedding-model-id` | FP `BEDROCK_MODEL_ID` and `REQUIRED_EMBEDDING_MODEL` in current CDK |
| `/ominsights/prod/context-engine/mcp-embedding-provider` | MCP/CE alignment input |

Before first real document:

- No service secret value may remain `REPLACE_ME`.
- FP and MCP embedding provider/model/dimensions must match the vector index.
- If `PARSER_PROVIDER=basic_text`, LlamaParse secret presence must not change prod parser selection.

## 10. Network Contract

The current AWS network design is cost-aware:

- `OmInsightsNetwork-prod` creates VPC/subnets/security groups and an S3 Gateway endpoint.
- `OmInsightsParkable-prod` owns NAT Gateway, Secrets Manager VPC endpoint, Bedrock runtime VPC endpoint, internal ALB, and Redis.

This matters for document processing:

| Dependency | Needs |
|------------|-------|
| S3 documents bucket | S3 Gateway endpoint is enough |
| Secrets Manager | Parkable Secrets Manager endpoint or NAT |
| Bedrock runtime | Parkable Bedrock runtime endpoint or NAT |
| OpenAI API | NAT Gateway; there is no VPC endpoint |
| LlamaParse API | NAT Gateway; there is no VPC endpoint |
| SQS send from Router Lambda | NAT Gateway or an SQS interface endpoint |
| Atlas over VPC peering | Peering routes and Atlas access list entry |
| Atlas public endpoint | NAT Gateway and restricted Atlas IP allowlist |

PoA gate:

- If production uses OpenAI embeddings, `OmInsightsParkable-prod` NAT must be active.
- If production uses Bedrock embeddings, Secrets Manager and Bedrock endpoints must be active.
- If Router Lambda sends to SQS without NAT, add an SQS VPC endpoint before relying on a no-NAT posture.
- Do not use Atlas `0.0.0.0/0` for real legal production data.

## 11. PoA Smoke Test

Use a synthetic non-client document. Do not use privileged real legal material for the first infrastructure proof.

### 11.1 API Upload Proof

1. Upload a small PDF/DOCX through Business Service API.
2. Confirm the BS response shape is stable and document appears in Mongo `documents`.
3. Confirm the production input queue receives and drains a message.
4. Confirm Router Lambda logs validation success.
5. Confirm Worker Lambda logs parse, chunk, embed, primary Mongo store, reference write, and status update.

Mongo checks:

```javascript
db.documents.findOne({ document_id: "<doc-id>" })
db.document_chunks.countDocuments({ document_id: "<doc-id>" })
db.document_chunks.find(
  { document_id: "<doc-id>" },
  { embedding: 0, content: 0 }
).limit(3)
```

Required document assertions:

- `processing_status` is `completed`.
- `chunks_count > 0` for default mode.
- `processing_error` is empty/null.
- `document_chunks` count equals `chunks_count`.
- Every sampled chunk has `embedding_provider`, `embedding_model`, and `embedding_dimensions`.
- No chunk has an empty `embedding`.

### 11.2 Retrieval Proof

Run MCP document search against a phrase known to appear in the uploaded test document.

Pass criteria:

- Vector search returns the uploaded document when vector index is expected.
- Text/regex fallback alone is not enough to sign off vector readiness.
- Search result is scoped to the correct `business_id`.
- Document-scoped search works when `document_id` is provided.

### 11.3 Delete Proof

Delete the test document through BS/UI.

Mongo/S3 pass criteria:

- `documents` no longer contains the document.
- `document_chunks` count for `document_id` is zero.
- Raw S3 object is deleted.
- Processed `extracted.md` / `metadata.json` artifacts are deleted or absent.
- If the documents bucket is versioned, user-delete proof shows no lingering raw or processed versions for the deleted document.
- MCP search no longer returns the deleted document.

### 11.4 Re-Upload Proof

Upload the same file name and same byte size twice as two separate documents.

Pass criteria:

- Both documents receive distinct SQS messages.
- Both process independently.
- Neither stays stuck in `uploaded`.

This proves the dedup key is document/action based, not filename/size based.

### 11.5 Legal Order PDF Proof

Use a non-client CNR whose provider payload has at least one order with a bare PDF filename.

Pass criteria:

- Business Service confirm/import creates or reuses the matter-owned project.
- `LEGAL_ORDER_PDF_DOWNLOAD_QUEUE_URL` is populated in the Business Service Lambda environment.
- The Legal Order PDF worker receives one FIFO message per stable provider order identity.
- The worker uses the provider `order-md/{filename}` path before any direct display URL fallback.
- The created document metadata includes `source_provider`, `source_cnr_number`, `source_order_id`, `source_order_filename`, and `source_order_key`.
- Re-importing the same CNR after deleting/archiving the matter does not create duplicate order PDFs in the matter project.
- Timeline rows link the PDF to the exact order/hearing date when provider `orderDate` and timeline dates match.

### 11.6 `.doc` Rejection Proof

Upload a non-client legacy binary Word `.doc` test file through the UI or Business Service API.

Pass criteria:

- The upload is rejected consistently with a user-safe message.
- The system must not accept `.doc` and then fail later because `basic_text` treated it as DOCX.

### 11.7 Delete During Processing Proof

Use a synthetic document and slow/failing parser test setup if needed.

Pass criteria:

- Delete the document while FP is still processing.
- Worker must not write new searchable chunks after delete.
- Final MongoDB state has no `documents` record and zero `document_chunks` for the document.
- Processed artifacts are absent or cleaned up by the delete path/recovery path.

## 12. DLQ and Stuck Processing

Current shared infra:

- Input DLQ exists.
- Worker DLQ exists.
- DLQ alarms exist in `OmInsightsObservabilityStack`.
- Alarm topic supports email subscription through `alarm_email`.

Remaining operator contract:

| Scenario | Expected Operator Action |
|----------|--------------------------|
| Input DLQ has messages | Inspect message, find document, either requeue or mark failed |
| Worker DLQ has messages | Inspect worker error, mark document failed or manually reprocess |
| Document `uploaded` > 30 min | Check input queue/DLQ and trigger logs |
| Document `processing` > 30 min | Check worker queue/DLQ and Worker Lambda logs |

Suggested query for stuck documents:

```javascript
db.documents.find({
  processing_status: { $in: ["uploaded", "processing"] },
  updated_at: { $lt: new Date(Date.now() - 30 * 60 * 1000) }
})
```

Before beta users, either keep this as a manual runbook or add a small recovery script. Do not build an admin recovery UI before measured need.

## 13. Hidden Deploy-Day Risks

| Risk | Current Reality | Mitigation |
|------|-----------------|------------|
| Private Lambda cannot reach public APIs | FP Lambdas run in private subnets; OpenAI/LlamaParse/SQS public calls need NAT unless endpoints exist | Keep Parkable NAT active or add required interface endpoints |
| SQS visibility too short | Prod config sets worker queue visibility to 1800s | Verify queue attribute after deploy |
| Legal order PDF queue missing | Imported court orders remain in pending/downloading and users do not get linked PDFs | Verify `LEGAL_ORDER_PDF_DOWNLOAD_QUEUE_URL`, worker event source, DLQ, and one synthetic CNR order-PDF proof |
| `.doc` accepted again without parser support | Users upload legacy Word files that the secure prod parser cannot parse | Keep `.doc` rejected unless a capable parser and tests are added |
| Delete races Worker | Deleted legal document becomes searchable after a slow Worker finishes | Write-time existence defense and rollback are implemented; still run delete-during-processing proof |
| Failed processing after vector write | Failed legal document remains searchable because chunks were written before a later S3/reference error | Generic pre-completion rollback is implemented; run reference-write-failure proof |
| Partial chunks visible before Ready | Large document inserts expose some chunks while status is still `uploaded`/`processing` | Mongo chunks are staged under `__indexing__:{business_id}` and published after reference artifacts; primary publish count must match expected chunks; run a multi-chunk proof |
| Empty upload zombie | Zero-byte upload creates metadata but FP rejects `file_size=0` message | BS rejects zero-byte and whitespace-only TXT files before storage/metadata |
| Versioned bucket keeps deleted files | S3 delete hides latest key but leaves old versions and storage cost | User delete and FP rollback purge versions where they own cleanup; decide lifecycle/audit-retention and test it |
| Overbuying infra early | Search Nodes, PrivateLink, ECS OCR workers, or canaries are built before evidence | Keep quality gates mandatory, but defer always-on cost until measured trigger |
| Secrets still placeholders | Secrets stack creates dummy values | Overwrite and test before service deploy |
| Atlas TLS failure | FP uses `certifi.where()`; Docker must include certifi | Verify Lambda Mongo connection before uploads |
| Shared package not published | FP Docker installs `ominsights-shared` from CodeArtifact | Publish version 0.6.4 before FP deploy; otherwise Docker build can fail or deploy stale shared primitives |
| Wrong vector dimensions | Atlas vector index dimension is fixed per index | Create index only after provider decision |
| Mixed provider corpus | FP and MCP can be configured independently | Use prod fail-fast guardrails and smoke search |
| DLQ alarms with no receiver | Topic exists; subscriber may be missing | Add/confirm email or Slack subscription |
| Docker image cold start | FP uses Docker Lambda image | Accept for beta or add provisioned concurrency later |
| CDK runtime warning | Current synth can warn about Node 20 deprecation | Upgrade local/deploy Node before serious prod operations |
| CDK VPC import warnings | Current synth imports VPC/subnet IDs from SSM token lists, which CDK warns cannot satisfy constructs needing concrete subnet lists at synth time | Current Lambda VpcConfig synthesizes, but keep this on the deploy-day watchlist; if a future construct needs concrete subnets, switch to lookup/import-list strategy |

## 14. Go / No-Go

### Go

Proceed to first real document only when:

- Tier 1 table is complete.
- Provider/model/dimensions are explicitly chosen.
- `vector_index` is READY with matching dimensions.
- FP and MCP embedding configs match.
- Synthetic upload-search-delete passes.
- Alarm subscriber is confirmed.

### No-Go

Do not process real legal production documents if:

- Production MongoDB is shared with local/dev data.
- Atlas vector index is missing or has the wrong dimensions.
- Secrets are placeholders.
- FP can call a parser/provider that violates the approved prod data boundary.
- `.doc` is re-enabled without a capable approved parser.
- Delete during processing can recreate searchable chunks.
- Delete proof ignores S3 object versions while bucket versioning is enabled.
- SQS DLQ alarms have no receiver.
- The smoke test cannot prove search and delete.

## 15. Remaining Work Queue

| Priority | Work | Status |
|----------|------|--------|
| P1 before first real doc | Execute Tier 1 infra gates | External setup, not code |
| P1 before first real doc | Run smoke upload-search-delete | Pending deployment |
| P1 before first real doc | Prove `.doc` rejection | Code implemented; proof required during smoke |
| P1 before first real doc | Prove in-flight delete and generic pre-completion rollback | Code implemented; proof required during smoke |
| P1 before first real doc | Prove S3 versioned-delete purge and decide lifecycle/audit policy | BS and FP version purge code implemented; lifecycle/audit/KMS policy remains |
| P1 before first real CNR import | Run Legal Order PDF proof | Pending deployment |
| P2 before beta users | MCP startup mismatch guard | Implemented; deploy config must set required provider/model/dimensions |
| P2 before beta users | Stuck-processing operator runbook/script | Manual query documented here |
| P2 before beta users | Richer FP dashboard panels | DLQ dashboard exists; service panels deferred |
| P2 before beta users | Restore drill for `chunks.jsonl` | Artifact implemented; restore rehearsal deferred |
| P3 after measured need | Presigned upload | Product decision after file-size evidence |
| P3 after measured need | Broader format support and malware scan/quarantine | Add when users need images/Office formats beyond current scope |
| P3 after retrieval evidence | Contextual retrieval v2 | Defer until baseline retrieval issues are measured |
| P3 before any provider migration | Reindex trigger/runbook | Deferred until migration |

## 16. Changelog

| Date | What | Why |
|------|------|-----|
| 2026-05-07 | Created PoA production readiness runbook for Document Processing | Code hardening is largely complete, but first-real-document readiness depends on Atlas, AWS networking, secrets, indexes, alarms, and smoke proof being executed in the right order |
| 2026-05-11 | Added Legal Order PDF worker queue and synthetic CNR order-PDF proof to PoA gates | eCourts imports now auto-download provider order PDFs through a dedicated BS worker path that must be deployed and smoke-tested separately from generic uploads |
| 2026-05-12 | Added first-real-document gates and cost-quality phasing | Records `.doc`, in-flight delete, S3 versioned-delete, `chunks.jsonl`, broader format, malware scan, and contextual retrieval decisions as phase gates so prod avoids irreversible mistakes without pre-beta overbuilding |
| 2026-05-12 | Recorded code-level prod-readiness closures | `.doc` rejection, in-flight delete defense, version-aware S3 purge, `chunks.jsonl`, FP/MCP embedding guardrails, and prod alarm-subscriber enforcement are implemented; external infra setup and smoke proof remain |
| 2026-05-12 | Added live E2E smoke-test findings | Local BS/FP/Mongo validation closed empty-upload zombie state, provider batching, staged chunk visibility, publish-count enforcement, local multipart logging, and Makefile CDK Python drift; PoA gates now call out multi-chunk staged-publish proof and 900s Worker timeout alignment. |
