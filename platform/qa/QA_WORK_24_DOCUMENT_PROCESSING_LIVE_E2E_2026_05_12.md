# QA Work 24: Document Processing Live E2E Validation

Date: 2026-05-12
Scope: File Processing live local integration against Business Service, FP FastAPI, MongoDB, and local storage.
Status: passed after fixes.

## How To Use This Report

| Need | Read |
|---|---|
| Know what was tested end-to-end | Sections 2-4 |
| See production-class bugs found during local traffic | Section 5 |
| Check what remains before first real AWS/Atlas prod document | Section 8 |

This report is historical QA evidence. Current runtime law lives in `.ai-playbooks/fp-playbook.md`, `ominsights-docs/om-insights-file-processing/FILE_PROCESSING_CURRENT_STATE.md`, and the PoA runbook.

## 1. Environment

| Component | Value |
|---|---|
| Business Service | Local FastAPI on `http://localhost:8005` |
| File Processing | Local FastAPI on `http://localhost:8002` |
| Database | MongoDB database `business-service` |
| Storage | Local shared upload directory under `om-insights-business-service/uploads/documents` |
| Parser | `basic_text` |
| Embedder | OpenAI `text-embedding-3-small`, 1536 dimensions |
| Test method | HTTP calls to BS/FP, direct MongoDB verification, local filesystem verification |

## 2. Pre-Test Cleanup

Initial dev-data cleanup removed stale data that could confuse live assertions:

| Cleanup Type | Result |
|---|---|
| Invalid legacy chunks | 15 chunks deleted across 4 old dev documents |
| Stuck test documents | Cleaned where found during test iterations |
| False completed documents | Cleaned where found during test iterations |
| Orphan raw local artifacts | Removed stale `fp_qa_*` local upload directories from earlier path-mismatch tests |

Final integrity sweep after all tests:

| Check | Result |
|---|---|
| Orphan chunk document IDs | 0 |
| Invalid embedding metadata chunks | 0 |
| False-completed documents | 0 |
| Test documents for this session | 0 remaining |
| Test raw/processed artifacts | 0 remaining |

## 3. Happy Path Results

| Flow | Result | Evidence |
|---|---|---|
| PDF upload -> process -> chunks/artifacts -> delete | PASS | `doc_9b3bea4c5213`, 1 chunk, deleted cleanly |
| DOCX upload -> process -> chunks/artifacts -> delete | PASS | `doc_66f6d16d58e6`, 1 chunk, deleted cleanly |
| TXT upload -> process -> chunks/artifacts -> delete | PASS | `doc_d8673d4e145e`, 1 chunk, deleted cleanly |
| Duplicate same filename/size upload | PASS | Both documents processed independently: `doc_60497e33e28b`, `doc_1c85ea605517` |
| Delete during processing | PASS | Delete returned success and no orphan chunks remained |
| Gate dry run | PASS | Valid payload returned `process`; missing document returned `reject/document_not_found`; status did not mutate |

For completed default-mode documents, MongoDB and artifact checks verified:

- Document `status=completed`, `chunks_count > 0`, `processing_error=null`.
- Chunks had non-empty 1536-dimensional embeddings.
- Chunks had `embedding_provider=openai`, `embedding_model=text-embedding-3-small`, `embedding_dimensions=1536`.
- Chunk indexes were sequential from zero.
- `extracted.md`, `metadata.json`, and `chunks.jsonl` existed before delete.
- Delete removed document metadata, chunks, raw file, and processed artifacts.

## 4. Large / Multi-Chunk Results

| Stress Test | Result | Evidence |
|---|---|---|
| Medium multi-chunk staging proof | PASS | 1.2 MB TXT produced 434 chunks; tenant-visible chunks before completion stayed 0; staged chunks after completion stayed 0 |
| Large local upload below 10 MB limit | PASS | 8.25 MiB TXT produced 2447 chunks; staged chunks after completion 0; invalid embedding chunks 0; delete removed chunks and metadata |

The large upload exercised provider batching, MongoDB batched chunk insert, staged publish, status polling, and delete cleanup against live local services.

## 5. Production-Class Bugs Found And Fixed

| Finding | Production Risk | Fix |
|---|---|---|
| OpenAI embedding request exceeded provider token cap on large documents | Large legal PDFs/TXTs could fail or timeout before writing chunks | `OpenAIEmbedder` now batches requests via `embedding.max_batch_size` / `OPENAI_EMBEDDING_BATCH_SIZE`, preserving order |
| Dev logging middleware captured multipart bodies | Local uploads could hang and legal file bytes could leak into logs | Shared dev middleware now skips multipart, binary, image, and large bodies |
| Default-mode chunks were written to tenant-visible `business_id` before processed artifacts/status completed | MCP could retrieve chunks from a document not yet Ready if queried mid-process | MongoDB vector store now stages under `__indexing__:{business_id}`, then publishes after artifacts are durable |
| Primary publish count was logged but not enforced | A publish bug could mark a document Ready while zero staged chunks moved into the tenant query scope | Pipeline now fails closed and rolls back if primary publish count differs from expected chunk count |
| BS chunk delete matched only published chunks | If FP crashed after staging but before publish, a later user delete could miss invisible staged chunks | BS `delete_chunks()` now deletes by published `business_id` and staged `target_business_id` |
| Empty TXT upload could create metadata and fail only in background FP validation | User could see an `uploaded` zombie document | BS upload route now rejects zero-byte files and whitespace-only TXT with `EMPTY_FILE` before storage/metadata/trigger |
| FP `make cdk-synth` used `python`, which is absent on this machine | Deployment verification could fail for contributors despite valid CDK code | FP Makefile now uses `.venv/bin/python` or `python3` through `CDK_APP_PYTHON` |
| Worker timeout was too low for large legal documents under provider retries and Mongo writes | Large docs could hit Lambda timeout and DLQ despite valid processing | Worker timeout and config are now 900s; worker queue visibility expectation remains 1800s |

## 6. Verification Commands

| Command | Result |
|---|---|
| `cd om-insights-file-processing && python3 -m pytest file_processor/tests/ -v` | PASS, 45 tests |
| `cd om-insights-business-service && python3 -m pytest tests/test_document_repository.py tests/test_document_service.py tests/test_user_document_upload_route.py tests/test_document_processing_trigger.py -v` | PASS, 19 tests |
| `cd ominsights-shared && python3 -m pytest tests/test_logging_contract.py -v` | PASS, 7 tests |
| `cd om-insights-business-service && make verify` | PASS |
| `cd om-insights-file-processing && make verify` | PASS |
| `cd om-insights-file-processing && make cdk-synth` | PASS after Makefile fix |

## 7. CDK / Infra Observations

`make cdk-synth` confirmed:

- Prod-entry FP env pins `EMBEDDING_PROVIDER=bedrock`, `REQUIRED_EMBEDDING_PROVIDER=bedrock`, `PARSER_PROVIDER=basic_text`, and `ALLOWED_PARSER_PROVIDERS=basic_text`.
- Worker Lambda timeout is 900s.
- S3 permissions include `s3:ListBucket`, `s3:ListBucketVersions`, `s3:DeleteObject`, and `s3:DeleteObjectVersion`.
- Bedrock invoke permission is present.

Non-blocking synth warnings to track before serious prod ops:

| Warning | Severity | Action |
|---|---|---|
| Node 20 reached EOL on 2026-04-30; CDK support ends for new releases after 2026-10-29 | P2 | Upgrade local/deploy Node runtime before long-lived prod operations |
| Imported VPC subnet/availability-zone values are list tokens | P2 | Accept for current synth; revisit if future constructs need concrete subnet route-table metadata |

## 8. Remaining Before First Real Production Document

These are external PoA gates, not code blockers:

| Gate | Status |
|---|---|
| Fresh M10+ Atlas cluster with no dev corpus | Required |
| Atlas VPC peering / private network path | Required |
| `vector_index` created with final Bedrock 1024 dimensions | Required |
| Standard and text indexes on `document_chunks` | Required |
| Secrets/SSM parameters populated for prod | Required |
| SQS queues and DLQs deployed before FP | Required |
| Alarm topic has a real subscriber | Required |
| Prod smoke test: upload -> completed -> chunks -> MCP search -> delete cleanup | Required |

## 9. Scores

| Dimension | Score | Reason |
|---|---:|---|
| Production correctness | 9.4/10 | Live flow, failure boundaries, delete cleanup, staged publish, and provider batching passed; real AWS smoke still pending |
| Scalability | 9.0/10 | SQS/FIFO/timeout/batched embed/batched Mongo writes are aligned for beta; queue sharding remains deferred until measured need |
| Maintainability | 9.2/10 | Protocol/DI/config pattern preserved; docs/playbook updated with live lessons |
| AWS readiness | 8.7/10 | CDK synth passes and prod guardrails are wired; external Atlas/VPC/secrets/alarm setup still required |
| PoA readiness | 8.5/10 | Code is ready for infra setup; first-real-document gates are explicit and must be executed in order |

## 10. Changelog

| Date | What changed | Why |
|---|---|---|
| 2026-05-12 | Created live E2E QA report for document processing | Captures local HTTP/Mongo/filesystem validation, production-class bugs found during live traffic, fixes applied, and remaining external prod gates. |
