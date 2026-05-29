# File Processing Service — Current State

> **Observed:** 2026-05-07
> **Last updated:** 2026-05-20
> **Status:** Observational current-state document — not target architecture
> **Playbook:** `.ai-playbooks/fp-playbook.md` is now the compact File Processing operating law. This document remains the evidence-backed runtime truth and debt registry.
> **Supersedes:** Historical root README content, root `ARCHITECTURE.md`, and root `FILE_PROCESSING_DESIGN_DECISION.md` for current-runtime decisions. Historical copies were removed after extracting the current runtime truth here; the repo root now has a minimal runtime README.
> **Central question this document answers:** What does each File Processing state actually guarantee today, and where are those guarantees weaker than they appear?

---

## Non-Goals

This document does not:
- Prescribe target architecture or a new status model
- Recommend implementation changes (those belong in tickets/backlog)
- Replace `.ai-playbooks/fp-playbook.md`
- Serve as a design doc or migration roadmap

## How To Use This Document

**For agents:** Read `.ai-playbooks/fp-playbook.md` first, then read Section 6 (Verified Gaps) and Section 12 (Anti-Pattern Learning and Next-on-Touch). If your change touches a gap area, fix the scoped gap when doing so is responsible and proportional (Fix-on-Touch Law per AGENTS.md). If the full fix is larger than the current task, creates avoidable risk, or distracts from the user's requested outcome, document the deferral and leave a concrete next-on-touch standard. If you discover a new gap, add it to Section 6 with evidence and update the Changelog.

**For humans:** This is the single source of truth for "what FP does today." If you find a claim here that doesn't match runtime, the doc is wrong — update it. The doc improves every time someone touches it (Eventual Perfectness).

---

## 1. Service Identity

**What FP is:** A pure async document processing worker. It receives work, processes it, writes results. It has no auth, no user-facing API surface, no CORS, no rate limiting at the HTTP layer, and no AI reasoning logic.

**What FP owns:**
- Downloading raw files from S3 (or local disk in dev)
- Parsing documents to clean Markdown text
- Chunking text into RAG-ready segments
- Generating vector embeddings for chunks
- Writing chunks + embeddings to MongoDB `document_chunks`
- Writing reference files (extracted text + metadata) to S3
- Updating document status in MongoDB `documents`

**What FP does NOT own:**
- User auth, file type/size validation, or upload (Business Service)
- Document metadata creation or lifecycle initiation (Business Service)
- Plan/quota enforcement before upload (Business Service)
- Vector similarity search at query time (MCP Server)
- AI orchestration, prompt assembly, or answer generation (Context Engine)

**Architectural law:** UI → BS → FP. FP is never called directly by the UI. BS owns the user-facing contract and document lifecycle. FP is a worker triggered by BS.

---

## 2. Status Lifecycle — What Each State Actually Guarantees Today

| Status | Who Sets It | What It Guarantees | Evidence |
|--------|-------------|-------------------|----------|
| `uploaded` | Business Service | File bytes stored (S3 or local), document metadata record exists in MongoDB, processing not yet started | `api/v1/user/documents/document_routes.py` upload_document() |
| `processing` | FP Gate (prod only) | In prod: Router gate accepted the message, validated no duplicates/limits/rate, and marked document before forwarding to worker queue. In local dev, this status is normally not set because the worker is called directly; documents move from `uploaded` to `completed` or `failed`. | `gate.py` _mark_processing(), `app.py` (local bypass) |
| `completed` (default mode) | FP Worker pipeline | Parsed, chunked, embedded, primary MongoDB chunks published into tenant query scope, reference files written to S3/local processed storage, status updated. Secondary chunk indexes may fail non-fatally. | `processing/document_processor.py` process(), _write_to_chunk_indexes(), _publish_chunk_indexes() |
| `completed` (knowledge_base mode) | FP Worker pipeline | Parsed and reference files written to S3. Zero chunks by design — KB mode only needs extracted text, not vector chunks. | `processing/document_processor.py` process(), knowledge_base branch |
| `failed` | FP Worker pipeline | Pipeline threw an exception, error message recorded in `processing_error` field, document is not usable for retrieval. | `processing/document_processor.py` _fail(), outer except block |

### The Central Contract

**`completed` has mode-specific meaning.**

- For default mode: after the P1 trust fix, `completed` means the authoritative MongoDB retrieval-store write succeeded. If MongoDB write fails, the pipeline re-raises and marks the document `failed`.
- For knowledge_base mode: `completed` correctly means "parsed text exists" — no chunks are expected.
- There is no status that distinguishes "parsed but not searchable" from "fully indexed and retrievable."

---

## 3. Runtime Flow

### Production (SQS Two-Lambda Split)

```
BS upload_document()
  → stores file to S3
  → creates document record (status=uploaded)
  → sends SQS message to Input Queue
      │
      ▼
Router Lambda (256MB, 30s timeout, concurrency 10)
  → parses SQS record
  → validates message format (Pydantic)
  → Gate checks: duplicate, file size, storage limits, S3 exists, rate limit
  → marks document status=processing
  → forwards to Worker SQS FIFO queue (MessageGroupId=business_id)
      │
      ▼
Worker Lambda (1024MB, 15min timeout, concurrency 5)
  → parses SQS record
  → validates message format (Pydantic)
  → builds DocumentProcessingContext
  → runs pipeline: download → parse → chunk → embed → store → reference → status
  → returns batch item failures for SQS partial retry
```

**Evidence:** `file_processor/lambdas/router/handler.py`, `file_processor/lambdas/worker/handler.py`, `file_processing_stack.py`

### Local Development (HTTP Direct to Worker)

```
BS upload_document()
  → stores file to local disk (start_all.sh defaults LOCAL_UPLOAD_DIR to
    /Users/yaswanthmuppala/Om_Projects/om-insights-business-service/uploads/documents)
  → creates document record (status=uploaded)
  → POST http://localhost:8002/process (background thread, fire-and-forget)
      │
      ▼
FP FastAPI app (app.py, port 8002)
  → validates request body (ProcessRequest model)
  → wraps as fake SQS record
  → calls WorkerService.process_record() directly
```

Local also exposes `POST /gate-check`, which dry-runs `DocumentGate` without forwarding to Worker SQS or mutating the document status. This is a confidence harness for duplicate, file-size, storage, existence, and rate-limit checks; it is not the default local processing path.

**Evidence:** `app.py`, `document_processing_trigger.py` (_FP_URL = "http://localhost:8002/process")

### Key Difference

Local `/process` exercises the Worker pipeline directly. Local `/gate-check` exercises the Router/Gate validation path as a dry-run. Production remains BS → SQS → Router Lambda → Worker Lambda.

For a component-by-component local vs production map, use `FILE_PROCESSING_LOCAL_VS_PROD.md`. Important environment nuance: `app.py` sets `ENVIRONMENT=local` by default before importing the worker container, but bootstrap config defaults missing `ENVIRONMENT` to `dev`, not local. If the worker container is imported outside `app.py` before `ENVIRONMENT=local` is set, factories build managed/prod-style adapters instead of local adapters.

---

## 4. Pipeline Steps (What Actually Executes)

The orchestration entrypoint is `processing/document_processor.py` `DocumentProcessor.process()`. Helper collaborators own embedding context, embedding validation, reference artifacts, rollback, and document status persistence.

| Step | What Happens | Failure Behavior |
|------|-------------|-----------------|
| 1. Download | `object_storage.get_object(bucket, key)` — local reads from disk, prod reads from S3 | Exception → pipeline fails, document marked `failed` |
| 2. Parse | LlamaParse (if API key configured) or BasicTextParser (PyMuPDF/python-docx/chardet) | Exception → pipeline fails |
| 3. Chunk | `DocumentChunker.chunk()` — header-based with fallback to paragraph then recursive | Empty result → pipeline fails with "no chunks" |
| 4. Embed | `embedder.embed_batch(texts)` — contextual embedding with document metadata prepended | Exception → pipeline fails |
| 5. Chunk Index | Iterates configured indexes, with `chunk_indexes[0]` as primary and index 1+ as secondary | Primary failure re-raises and marks document `failed`; secondary failures log and continue; empty index list logs and continues |
| 6. Reference Artifacts | Writes `extracted.md`, `metadata.json`, and default-mode `chunks.jsonl` to `processed/{business_id}/{document_id}/` | Exception → pipeline fails |
| 7. Status Update | Tenant-scoped document status update through `DocumentStatusRepository` | Exception → pipeline fails |

**Knowledge_base mode:** Steps 3-5 are skipped entirely. Only parse, reference write, and status update execute.

**Evidence:** `processing/document_processor.py`, `processing/reference_artifacts.py`, `processing/rollback.py`, `repositories/document_status.py`

---

## 5. Configuration Truth — What Config Says vs What Runtime Does

| Concern | Config/YAML Says | Runtime Actually Does | Evidence |
|---------|-----------------|----------------------|----------|
| Embedding provider | `embedding.provider: openai`; `embedding.model: text-embedding-3-small` | Local/default uses OpenAI for test-data development. Prod-entry CDK/SSM pins Bedrock Titan before the first real corpus. | `document_worker_config.yaml`, `factories/embedder.py`, `file_processing_stack.py`, `secrets_stack.py` |
| Embedding dimensions | `embedding.dimensions: 1536` | Local/default OpenAI uses 1536 dimensions. Prod-entry Bedrock uses 1024 dimensions and the Atlas `vector_index` must match. | `document_worker_config.yaml`, `bootstrap/validation.py`, `file_processing_stack.py`, `secrets_stack.py` |
| Embedding timeout | `embedding.timeout_seconds: 60` | OpenAI client receives an explicit timeout so embedding calls do not consume the whole Worker Lambda budget. | `document_worker_config.yaml`, `adapters/embeddings/openai.py`, `factories/embedder.py` |
| Embedding batch size | `embedding.max_batch_size: 128` | OpenAI local/default requests are split into provider-sized batches. Live near-10MB TXT testing hit OpenAI's request token cap before batching; batching preserves order and avoids one giant embedding request. | `document_worker_config.yaml`, `adapters/embeddings/openai.py`, `factories/embedder.py`, `test_openai_embedder.py` |
| Parser provider | `parser.provider: auto`; `guardrails.allowed_parser_providers` empty by default | Local/dev auto mode preserves current behavior: use LlamaParse when credentials exist, otherwise BasicText. Prod CDK pins `PARSER_PROVIDER=basic_text` and `ALLOWED_PARSER_PROVIDERS=basic_text` so confidential client documents do not leave AWS because a LlamaParse secret exists. | `document_worker_config.yaml`, `factories/parser.py`, `bootstrap/validation.py`, `file_processing_stack.py` common_env |
| LlamaParse timeout | `llamaparse.timeout_seconds: 240` | Explicitly passed to LlamaParse `max_timeout` and `job_timeout_in_seconds`, below the 900s Worker Lambda timeout. | `document_worker_config.yaml`, `adapters/parsers/llamaparse.py` |
| Mongo chunk insert batch size | `mongodb.chunk_insert_batch_size: 100` | MongoDB chunk inserts are batched and staged outside tenant query scope, then published only after reference artifacts are durable. | `document_worker_config.yaml`, `repositories/mongo_chunk_index.py`, `processing/document_processor.py` |
| Embedding guardrail | Required provider/model/dimensions empty by YAML default | Prod-entry CDK/SSM now sets `REQUIRED_EMBEDDING_PROVIDER=bedrock`, `REQUIRED_EMBEDDING_MODEL=amazon.titan-embed-text-v2:0`, and `REQUIRED_EMBEDDING_DIMENSIONS=1024` so the first real corpus starts on the final provider contract. Local/default YAML remains OpenAI for test-data development. | `document_worker_config.yaml`, `bootstrap/validation.py`, `file_processing_stack.py` common_env |
| S3 Vectors | `s3_vectors.enabled: false` in config | Disabled/stubbed by default. `MongoChunkIndexRepository` is the only active chunk index locally. In prod, S3VectorsStore is added to the list, but the current root CDK stack does not set `S3_VECTORS_ENABLED`, so the adapter defaults to no-op stub mode unless explicitly enabled elsewhere. | `document_worker_config.yaml`, `factories/chunk_indexes.py`, `adapters/vector_indexes/s3_vectors.py` enabled flag |
| Vertical parsing instruction | Defined in `verticals_config.yaml` (legal has detailed instruction) | **Never injected.** Parser is constructed once at container cold start from global `llamaparse.*` config. Pipeline never reads `vertical_config.parsing.parsing_instruction` and passes it to the parser. | `factories/parser.py`, `vertical_loader.py` _build_parsing() |
| Subscription tier limits | Defined in `verticals_config.yaml` (free/pro/enterprise) | **Never enforced.** Gate only uses vertical-based limits. `get_subscription_tier_limits()` exists but is never called. | `verticals_config.yaml` subscription_tiers section, `gate.py` _get_limits() |
| Database name | `mongodb.database: ominsights` (worker config default) | Prod CDK overrides to `business-service` via `MONGODB_DATABASE` env var | `file_processing_stack.py` common_env |

### Why This Matters

The embedding truth is the most dangerous drift. Local/dev chunks are OpenAI 1536d test-data chunks, while PoA production is Bedrock Titan 1024d from the first real corpus. MCP `document_search` must use the same provider/model/dimensions as FP for the target environment. If either side changes independently, retrieval breaks silently because cosine similarity between different embedding spaces is meaningless.

---

## 6. Verified Gaps (Silent Correctness Drift)

### Closed 2026-05-06: Chunk Index Write Failure → False `completed`

**Previous behavior:** `_write_to_chunk_indexes()` iterated all stores. If MongoDB chunk write threw, the exception was caught, logged, and swallowed. Pipeline proceeded to Step 6 and Step 7. Document was marked `completed` with `chunks_count=N`.

**Current behavior:** `chunk_indexes[0]` is the primary retrieval store. If it throws, the exception is re-raised so the outer pipeline marks the document `failed` and records `processing_error`. Secondary stores remain non-fatal.

**Impact:** Default-mode `completed` now means the authoritative MongoDB chunk write succeeded and FP did not store empty/mismatched embedding vectors. It still does not prove MCP query-time embedding/model alignment, cache freshness, or delete cleanup.

**Evidence:** `processing/document_processor.py` _write_to_chunk_indexes(), EmbeddingValidator.validate(); `file_processor/tests/test_pipeline_vector_store_contract.py`.

---

### Closed 2026-05-12: Partial Chunk Visibility Before `completed`

**Previous behavior:** For large documents, MongoDB chunks were inserted directly under the real `business_id` before reference artifacts were written and before document status was set to `completed`. MCP searches by `business_id`, so a query during processing could retrieve partial chunks from a document that was still `uploaded` or later failed.

**Current behavior:** MongoChunkIndexRepository stages chunks with `business_id="__indexing__:{business_id}"`, `target_business_id={business_id}`, and `searchable=false`. After reference artifacts are written and the document still exists, FP publishes chunks by moving them to the real `business_id`, setting `searchable=true`, and then marking the document `completed`. Primary publish failure or publish-count mismatch is fatal and rolls back staged chunks.

**Impact:** Default-mode `completed` means the primary chunks have been published into the authoritative tenant scope. In-flight chunks are not visible to MCP's tenant-scoped retrieval path.

**Evidence:** `repositories/mongo_chunk_index.py` `store_vectors()` / `publish_vectors()`; `processing/document_processor.py` `_publish_chunk_indexes()`; `test_mongo_chunk_index_repository.py`; live medium upload QA on 2026-05-12 processed 434 chunks with zero tenant-visible chunks before completion and zero staged chunks after completion; live large upload QA processed 2447 chunks and deleted cleanly.

---

### Gap 2: Vertical Parsing Instructions — Defined But Not Wired

**What happens:** `verticals_config.yaml` defines detailed `parsing_instruction` for legal (and a default). `VerticalConfigLoader` loads it. But `_build_parsing()` in the loader doesn't include `parsing_instruction` in the `VerticalParsing` dataclass. The parser is constructed once at container init from global config, not per-document.

**Impact:** All documents are parsed with the same global LlamaParse settings regardless of vertical. Legal-specific extraction rules (preserve clause numbering, keep signature blocks, etc.) are not applied.

**Evidence:** `verticals_config.yaml` legal.parsing.parsing_instruction, `vertical_loader.py` VerticalParsing dataclass (no parsing_instruction field), `factories/parser.py` LlamaParse parser factory.

---

### Gap 3: Subscription Tier Limits — Defined But Not Enforced in FP

**What happens:** `verticals_config.yaml` defines free/pro/enterprise tiers with different storage and document limits. `VerticalConfigLoader.get_subscription_tier_limits()` exists. Neither the gate nor the pipeline ever calls it.

**Impact:** FP gate enforces vertical-level limits only. A free-tier user gets the same FP processing limits as a pro user. This is acceptable because BS enforces plan limits via `check_entitlement()` before triggering FP — but the FP-side defensive enforcement is absent.

**Evidence:** `verticals_config.yaml` subscription_tiers, `gate.py` _get_limits() (only calls get_limits_for_vertical, never get_subscription_tier_limits).

---

### Closed 2026-05-06: `datetime.utcnow()` Used Throughout

**Previous behavior:** Multiple files used deprecated `datetime.utcnow()` instead of `datetime.now(timezone.utc)`.

**Closed locations:**
- `repositories/document_status.py` mark_completed(), mark_failed()
- `processing/reference_artifacts.py` write()
- `models/document.py` DocumentProcessingResult.processed_at
- `repositories/mongo_chunk_index.py` store_vectors() created_at
- `ingestion/gate.py` _mark_processing()

**Current behavior:** The reviewed FP code no longer contains `datetime.utcnow()`. Touched timestamp paths use timezone-aware UTC.

---

### Closed 2026-05-06: Hardcoded `"legal"` Fallback in Gate

**Previous behavior:** `gate.py` used `vertical = message.vertical or "legal"`. The pipeline fallback had already moved to neutral `default`, but the production gate still had the domain-specific fallback.

**Current behavior:** `gate.py` now uses `vertical = message.vertical or "all"`, matching the `DocumentProcessingMessage` neutral default.

**Impact:** Empty or missing vertical no longer leaks legal-specific behavior into the FP shell.

**Evidence:** `gate.py` validate_and_route(), `processing/document_processor.py` _write_to_chunk_indexes().

---

### Gap 6: Reindex Lambda Deployed With No Trigger

**What happens:** CDK stack creates a `ReindexLambda` (1024MB, 15-min timeout, same worker handler) but attaches no SQS event source or EventBridge rule.

### Gap 7: No Completion Callback/Event for Downstream Source-Ledger Reconciliation

**What happens:** FP updates the `documents` record to `completed` or `failed`, but it does not emit a processing-completion event or call a BS-owned callback after that status change. BS Legal currently reconciles matter source ledgers lazily when matter detail, brief status, or brief refresh code reads the matter.

**Impact:** If a lawyer links a document while it is still processing, the Legal matter can sit in `evidence_pending` until a later read path reconciles it. The document may already be searchable, but the Legal intelligence brief may not immediately show `refresh_available`. This is not a data-loss bug, but it is a product freshness gap.

**Next-on-touch standard:** When touching FP worker completion, document status updates, SQS/event wiring, or BS document callbacks, add an authenticated completion/failure event from FP to BS. The payload should include `business_id`, `document_id`, `status`, `processing_mode`, `chunks_count`, `processed_at`, and safe failure classification. Do not include extracted text, embeddings, chunk contents, or vertical-specific meaning. BS Legal should map the document to linked matters and call Legal source-ledger reconciliation; FP must not import or mutate Legal collections.

**Evidence:** `file_processor/processing/document_processor.py` marks completion/failure through `DocumentStatusRepository`; `om-insights-business-service/services/verticals/legal/matters/lifecycle/source_recording.py` owns Legal source-ledger reconciliation and uses document status plus `chunks_count` as the v1 processing fingerprint.

### Closed 2026-05-09: Local `/process` Dropped BS Metadata

**Previous behavior:** Business Service sent document `metadata` to File Processing, but the local FastAPI `ProcessRequest` did not accept `metadata` or `processing_mode`. Local worker-direct processing silently discarded matter/project/order context before contextual embedding.

**Current behavior:** Local `/process` accepts the same metadata fields used by the production SQS message. The pipeline also carries config-allowed small scalar context fields into vector metadata and processed reference metadata. The allowlist lives in `document_worker_config.yaml` under `context_metadata.allowed_keys`, so vertical-specific provenance names are data/config, not pipeline shell code.

**Impact:** Legal order PDFs auto-downloaded from court data stay attached to the matter context during local testing and downstream retrieval/debugging.

**Impact:** The Lambda exists in AWS but is never invoked. It's presumably for manual/admin-triggered reindexing but has no wiring.

**Evidence:** `file_processing_stack.py` ReindexLambda construct (no add_event_source call).

---

### Closed 2026-05-06: Local Gate Confidence Path

**Previous behavior:** `app.py` only called `WorkerService.process_record()` directly. No RouterService, no DocumentGate, no duplicate/limit/rate/existence checks were locally exercisable.

**Current behavior:** `POST /process` remains the fast worker-direct local path. `POST /gate-check` runs `DocumentGate.validate_and_route(..., mark_processing=False)` so developers can verify gate behavior locally without SQS forwarding or status mutation.

**Evidence:** `app.py` gate_check(); `gate.py` mark_processing flag; `test_gate_contract.py`.

---

### Closed 2026-05-10: Worker Retry Classification Was Mostly Bypassed

**Previous behavior:** `WorkerService` had retry classification for typed processing exceptions, and `worker_handler.py` only returned SQS batch item failures when a result had `status="failed"` and `retryable=true`. But `DocumentProcessor.process()` caught broad exceptions internally, updated the document to `failed`, and returned `DocumentProcessingResult(status="failed")` without a `retryable` field.

**Current behavior:** `WorkerService` now classifies failed pipeline results before returning to the Lambda handler. Transient failures such as provider/Mongo timeouts return `retryable=true`; deterministic content failures such as empty parser output, no chunks, or malformed embeddings return `retryable=false`.

**Impact:** The document status still records the failure, and the SQS partial-retry contract now receives the retry signal it needs for transient failures.

**Evidence:** `processing/document_processor.py` outer `except`, `worker_service.py` _run_pipeline(), `lambdas/worker/handler.py` batchItemFailures logic, `test_worker_service_retry_contract.py`.

---

### Gap 9: Historical Orphan/Stuck Data Needs Admin Recovery

**What happens:** Browser/Mongo QA on 2026-05-07 found current uploads and deletes behaving correctly, but a manual Mongo audit also found older residue: seven orphan chunk document IDs with no matching `documents` record and one 22-day-old document stuck in `processing`.

**Impact:** This is not evidence that the current upload/delete path is broken; the new UI/Mongo test confirmed current delete removes records, chunks, raw files, and processed artifacts. It is evidence that production needs an admin cleanup/recovery task for historical or DLQ/stuck states.

**Evidence:** Manual Mongo audit on `business-service.documents` and `business-service.document_chunks`; see `DOCUMENT_PROCESSING_END_TO_END_REQUIREMENTS.md` changelog entry dated 2026-05-07.

---

### Closed 2026-05-12: `.doc` Was Accepted But BasicTextParser Is DOCX-Oriented

**Previous behavior:** Business Service and the UI accepted legacy `.doc` uploads. FP `BasicTextParser` treated `.doc` the same as `.docx` and called `python-docx`, which is built for modern Open XML Word documents, not old binary Word `.doc` files.

**Current behavior:** `.doc` is rejected at the BS upload route and removed from the UI file picker/validation. Current accepted formats are PDF, DOCX, and TXT.

**Phase guidance:** Do not broaden format support yet. Re-enable `.doc` only when a capable parser provider is selected and tested.

**Evidence:** `api/v1/user/documents/document_routes.py` allowed extensions exclude `.doc`; `document-upload-modal.component.ts` accepts `.pdf,.docx,.txt`; `tests/test_user_document_upload_route.py` rejects `application/msword`.

---

### Closed 2026-05-12: Delete/Failure Could Leave Searchable Chunks

**Previous behavior:** Delete cleanup removed metadata, raw files, processed artifacts, and chunks on the normal path. However, if raw S3 purge, processed artifact purge, or chunk cleanup failed, BS could still delete metadata and leave confidential artifacts or searchable orphan chunks behind. Separately, if FP wrote chunks and then failed while writing reference artifacts, the document could be marked `failed` while its chunks remained searchable.

**Current behavior:** BS user delete now fails closed if raw storage purge, processed artifact purge, or `document_chunks` cleanup fails, preserving metadata so the delete can be retried instead of hiding confidential evidence. Chunk cleanup matches both published chunks (`business_id`) and FP staged chunks (`target_business_id`) so a worker crash between stage and publish does not leave undeleted staged residue. FP tracks vector/reference writes during processing and rolls back chunks/reference files before marking a document failed when deletion races or generic pre-completion failures happen after writes.

**Residual risk:** This is an application-level race defense, not a distributed transaction across documents/chunks/S3. Periodic orphan cleanup is still useful for historical residue and rare failure windows.

**Evidence:** `document_service.py` `DocumentDeletionCleanupError`, `_delete_from_s3()`, `_delete_s3_prefix()`; `api/v1/user/documents/document_routes.py` delete route 500 mapping; `processing/document_processor.py` `_rollback_artifacts_after_failure()`, `rollback.delete_from_chunk_indexes()`, `rollback.delete_reference_files()`; `test_document_service.py`; `test_user_document_upload_route.py`; `test_pipeline_vector_store_contract.py`.

---

### Closed 2026-05-12: No `chunks.jsonl` Disaster-Recovery Artifact

**Previous behavior:** FP wrote raw files, `extracted.md`, and `metadata.json`. Live chunks and embeddings existed only in MongoDB `document_chunks`.

**Current behavior:** Default-mode processing writes `processed/{business_id}/{document_id}/chunks.jsonl` with chunk text, provenance, provider/model/dimensions, and vectors. Knowledge-base mode skips it because it intentionally has zero chunks.

**Phase guidance:** Treat `chunks.jsonl` as disaster recovery only, not a retrieval store. It must be deleted with the document and remains valid only under the same embedding contract.

**Evidence:** `processing/document_processor.py` `_write_reference_artifacts()`, `_chunks_jsonl()`; `test_pipeline_vector_store_contract.py`; BS processed-prefix delete covers `chunks.jsonl`.

---

### Closed 2026-05-12: Empty Upload Could Stay `uploaded`

**Previous behavior:** BS accepted a zero-byte TXT upload and created document metadata. FP's SQS/local message model rejects `file_size=0`, so the local worker returned a validation failure without the pipeline marking the document `failed`. The document stayed in `uploaded`.

**Current behavior:** BS rejects zero-byte uploads and whitespace-only TXT uploads with `EMPTY_FILE` before storage, metadata creation, trigger, or usage recording.

**Impact:** Empty uploads cannot create zombie document metadata locally or in production.

**Evidence:** `api/v1/user/documents/document_routes.py` upload boundary check; `test_user_document_upload_route.py`; live E2E QA on 2026-05-12.

---

### Gap 13: Format Expansion Needs Malware/Quarantine Decision

**What happens:** Current accepted formats are limited to PDF, DOCX, TXT. Images, legacy DOC, PPTX, XLSX, CSV, HTML, and RTF are not accepted. If Office/image support is added later, FP/BS will process files from potentially untrusted sources.

**Impact:** Legal firms receive documents from courts, clients, and opposing parties. Office files and malformed PDFs/images can carry malware or parser exploit payloads. Expanding formats without a scan/quarantine decision creates a security gap.

**Phase guidance:** Do not build malware scanning now for the current pre-prod path. Before accepting broader Office/image uploads in production, decide whether BS/S3 should quarantine and scan files before FP parses them.

**Evidence:** `api/v1/user/documents/document_routes.py` and the UI upload modal accept only PDF/DOCX/TXT today; current FP has no scan/quarantine step before parser execution.

---

### Closed 2026-05-12: S3 Versioning Meant Delete Might Not Purge Prior Versions

**Previous behavior:** The shared storage stack creates the production documents bucket with `versioned=True`. A normal object delete could leave older object versions behind unless the delete path explicitly removed versions or lifecycle policies expired noncurrent versions.

**Current behavior:** Business Service delete uses `list_object_versions` plus `delete_objects` with `VersionId` for both the raw object and processed prefix. The BS Lambda IAM policy includes `s3:DeleteObjectVersion` and `s3:ListBucketVersions`.

**Residual decision:** Bucket-level lifecycle, audit retention, and KMS policy still need a production infra decision. The user-delete path is now immediate purge by code.

**Evidence:** `document_service.py` `_delete_s3_versions()`, `_delete_from_s3()`, `_delete_s3_prefix()`; `business_service_stack.py` S3 IAM actions; `test_document_service.py`.

---

## 7. Stale Artifacts (Dangerous for Future Agents)

| File | Why It's Dangerous | What It Claims vs Reality |
|------|-------------------|--------------------------|
| Historical root `README.md` | Removed after extraction because it described a different product | Claimed: "Om-insights-backend" processes sales/inventory data, uses DynamoDB, EFS, has Context Engine module inside FP, S3 upload events trigger routing. Reality: FP is a document RAG pipeline triggered by SQS from BS. |
| Historical root `ARCHITECTURE.md` | Removed after extraction because it presented aspirational migration target as current architecture | Claimed: S3 Vectors is primary store, Bedrock Titan 1024d is the embedder, chunk files written to S3 per-chunk. Reality: MongoDB is primary, OpenAI 1536d is the embedder, no per-chunk S3 files. |
| Historical root `FILE_PROCESSING_DESIGN_DECISION.md` | Removed after extraction because its choices were not followed | Recommended: LlamaIndex orchestration, S3 Vectors primary, Bedrock Titan. Actual: Custom pipeline, MongoDB primary, OpenAI embeddings. |
| `DOCUMENT_UPLOAD_FLOW.md` | Still useful as a flow companion, but partially superseded by this current-state doc | It now carries a current-state warning and updated embedding/storage notes, but this current-state doc remains authoritative when the two conflict. |
| Historical root `template.yaml` | Removed after extraction because it pointed at stale SAM/Python 3.9 packaging paths | Active deployment is Docker Lambda through the CDK stack in `infra/`. |
| Historical `file_processor/src/` and `file_processor/di/` paths | Removed after the Lambda composition refactor because they were only old import wrappers | Active entrypoints and composition roots now live under `file_processor/lambdas/`; factories and bootstrap code live under `file_processor/factories/` and `file_processor/bootstrap/`. |

**All three major historical docs were removed after current truth was extracted into this file.**

---

## 8. Boundary Contracts

### BS → FP Message Contract

**Model:** `DocumentProcessingMessage` in `file_processor/models/document.py`

| Field | Type | Source | Notes |
|-------|------|--------|-------|
| schema_version | str | BS | "1.0.0" |
| action | str | BS | "parse" / "reindex" / "delete" |
| document_id | str | BS (MongoDB _id) | |
| user_id | str | BS (JWT sub) | |
| business_id | str | BS (JWT business_id) | |
| filename | str | BS (original upload name) | |
| mime_type | str | BS (content_type) | |
| s3_bucket | str | BS config | |
| s3_key | str | BS (storage_key) | Format: `documents/{business_id}/{document_id}.{ext}` |
| file_size | int | BS (len(content)) | |
| vertical | str | BS (user profile) | Default: "all" |
| metadata | dict? | BS (user tags) | Optional |
| processing_mode | str | BS | "default" / "knowledge_base" |
| idempotency_key | str? | BS | `{document_id}:{action}` for SQS FIFO dedup; same filename+size re-uploads must remain distinct documents |

### FP → MongoDB Chunk Schema

**Collection:** `document_chunks` in the `business-service` database (prod)

| Field | Type | Notes |
|-------|------|-------|
| _id | str | `chunk_{document_id}_{chunk_index:04d}` |
| document_id | str | Links to `documents._id` |
| user_id | str | Owner |
| business_id | str | Tenant isolation for MCP search |
| chunk_index | int | Order in document (0-based) |
| content | str | Actual text |
| content_length | int | Character count |
| start_char | int | Position in source text |
| end_char | int | Position in source text |
| page_number | int? | Source page (from PAGE_BREAK markers) |
| heading | str? | Section heading |
| embedding | list[float] | Vector length must match the environment contract: local/default OpenAI 1536d, prod-entry Bedrock 1024d |
| embedding_provider | str | Provider used for stored vectors, e.g. `openai` locally or `bedrock` in PoA production; required for mixed-corpus detection |
| embedding_model | str | Model used for stored vectors, e.g. `text-embedding-3-small` locally or `amazon.titan-embed-text-v2:0` in PoA production |
| embedding_dimensions | int | Actual stored vector dimensions for default-mode chunks |
| document_filename | str | Original filename |
| document_type | str? | From metadata |
| vertical | str | User's vertical |
| created_at | datetime | When chunk was written |

### FP → S3 Reference Layout

```
processed/{business_id}/{document_id}/
├── extracted.md       # Full parsed text (Markdown)
├── metadata.json      # Processing metadata (doc_id, chunks_count, model, timestamp)
└── chunks.jsonl       # Default-mode DR artifact with chunk text/provenance/vectors
```

### BS Upload Constraints (Front Door)

| Constraint | Value | Evidence |
|------------|-------|----------|
| Max file size | 10MB by current settings default | `routes.py` reads `get_settings().max_file_size_mb` |
| Allowed MIME types | application/pdf, application/vnd.openxmlformats-officedocument.wordprocessingml.document, text/plain | `routes.py` allowed_types list |
| Allowed extensions | .pdf, .docx, .txt | `routes.py` allowed_extensions list |

**Mismatch:** FP legal vertical config allows 100MB and broader format intent. BS currently defaults to 10MB through settings and the UI modal has a matching client-side cap. The front door is stricter than FP's own vertical config. This is acceptable for now but will block legal users uploading large court bundles unless beta file-size needs are measured and the transport evolves.

**Parser truth:** `.doc` is no longer accepted at the BS/UI boundary. Re-enable it only after a capable parser provider is selected and tested.

---

## 9. Component Map

| File | Responsibility |
|------|---------------|
| `app.py` | Local FastAPI entrypoint (port 8002), wraps WorkerService and exposes dry-run `/gate-check` |
| `file_processor/lambdas/router/handler.py` | Router Lambda handler (thin shared Lambda wrapper + SQS loop + RouterService call) |
| `file_processor/lambdas/router/container.py` | Router composition root and dependency wiring |
| `file_processor/lambdas/worker/handler.py` | Worker Lambda handler (thin shared Lambda wrapper + SQS loop + WorkerService call) |
| `file_processor/lambdas/worker/container.py` | Worker composition root and dependency wiring |
| `file_processor/lambdas/reindex/handler.py` | Reindex Lambda import path; delegates to Worker today so future reindex logic can split cleanly |
| `file_processor/services/router_service.py` | Gate validation orchestration |
| `file_processor/services/worker_service.py` | Pipeline orchestration, error classification |
| `file_processor/ingestion/gate.py` | DocumentGate — duplicate, size, storage, S3, rate checks |
| `file_processor/processing/document_processor.py` | DocumentProcessor — the 7-step pipeline orchestrator |
| `file_processor/processing/embedding_context.py` | Builds embedding-only contextual text and safe metadata passthrough |
| `file_processor/processing/embedding_validation.py` | Fails empty, missing, or dimension-inconsistent embeddings before storage |
| `file_processor/processing/reference_artifacts.py` | Writes `extracted.md`, `metadata.json`, and `chunks.jsonl` |
| `file_processor/processing/rollback.py` | Rolls back chunk indexes and processed reference artifacts after failure/delete races |
| `file_processor/adapters/embeddings/openai.py` | OpenAI embedding adapter (local/default path; prod-entry uses Bedrock through the configured provider switch) |
| `file_processor/adapters/embeddings/bedrock.py` | Bedrock Titan embedding adapter |
| `file_processor/adapters/parsers/llamaparse.py` | LlamaParse parser adapter |
| `file_processor/adapters/parsers/basic_text.py` | PyMuPDF/python-docx fallback parser adapter |
| `file_processor/chunking/document_chunker.py` | Header-based + paragraph + recursive chunking |
| `file_processor/repositories/mongo_chunk_index.py` | MongoChunkIndexRepository — primary chunk index and staged publish semantics |
| `file_processor/repositories/document_status.py` | Tenant-scoped document existence and status persistence |
| `file_processor/adapters/object_storage/local.py` | Local disk object-storage adapter (dev only) |
| `file_processor/adapters/object_storage/s3.py` | S3 object-storage adapter |
| `file_processor/adapters/vector_indexes/s3_vectors.py` | Secondary S3 Vectors adapter/stub |
| `file_processor/factories/` | Provider/adapter factories for parser, embedder, storage, chunk indexes, and Mongo client |
| `file_processor/bootstrap/` | Config overrides and cold-start validation guardrails |
| `file_processor/config/verticals_config.yaml` | Vertical-specific limits, parsing, chunking, vectors |
| `file_processor/config/processing_lambdas_config/` | Worker and Router YAML configs |
| `file_processor/config/vertical_loader.py` | VerticalConfigLoader — loads and caches vertical settings |
| `file_processor/contracts/` | Protocol definitions (record processor, document processor, parser, chunker, embedder, gate, object storage, chunk index) |
| `file_processor/exceptions/` | Typed exception hierarchy |
| `file_processor/models/document.py` | Pydantic models (message, context, chunk, result, gate) |
| `infra/stacks/file_processing_stack.py` | CDK stack (Router + Worker + Reindex Lambdas) |

---

## 10. Verification Performed

| Check | Result |
|-------|--------|
| `python3 -m compileall -q app.py file_processor` | Pass — no syntax errors |
| `python3 -m pytest file_processor/tests/ -v` | Pass — chunk-index trust, embedding/parser config, provider guardrail, metadata, and gate dry-run tests passed |
| CDK stack review | Confirms Docker-based Lambdas, prod-entry Bedrock guardrails, business-service DB |
| BS trigger review | Confirms HTTP local / SQS prod split |
| MCP document_search review | Confirms MongoDB `document_chunks` as retrieval source |
| Config vs env var review | Confirms worker config defaults to OpenAI and env overrides remain available |
| Lambda composition contract tests (2026-05-20) | Pass — active `lambdas/*` imports work, legacy handler paths remain compatible, and Router import does not load parser/embedder provider modules |
| Shared runtime contract tests (2026-05-20) | Pass — shared Lambda/SQS helpers, lazy web/cache imports, context propagation, and core container import contracts |
| Browser upload QA + Mongo polling (2026-05-07) | Pass — real Chrome upload showed `uploaded -> chunks inserted -> completed`; final Mongo state had `status=completed`, `chunks_count=4`, four chunks, raw local file, `extracted.md`, and `metadata.json` |
| Browser delete QA + Mongo/local artifact check (2026-05-07) | Pass — UI delete removed the QA document records, `document_chunks`, raw local files, and processed local folders |
| Manual Mongo consistency audit (2026-05-07) | Current completed docs had no chunk-count mismatches and all sampled embeddings were 1536d OpenAI; historical residue remains: 7 orphan chunk doc IDs and 1 stale `processing` document |

---

## 11. Lean Scalable Strategy Frame

This section records the agreed sequencing lens for future work. It is not implementation law and does not replace a future `.ai-playbooks/` promotion.

### Keep The Boundary, Improve The Transport

The durable invariant is **UI → Business Service owns auth, metadata, tenant scope, and document lifecycle**. File bytes do not have to pass through Business Service forever. Presigned S3 upload is the scalable version of the current architecture, not a new UI → FP architecture. UI must still never call FP directly.

### Harden State Guarantees Before Adding Richer States

The highest-leverage runtime hardening is to make the active retrieval store write part of the default-mode completion contract. For the current runtime, that means MongoDB `document_chunks` must succeed before a default-mode document can be marked `completed`. S3 Vectors can remain secondary/non-fatal until it is explicitly promoted to an authoritative retrieval store.

### Align Config Truth Before Provider Migration

Local/default behavior and current development data remain OpenAI-friendly. Production-entry configuration is now Bedrock-aligned before first real data so future provider changes are deliberate reindex events, not accidental embedding-space drift.

### Defer Product-Dependent Upload Work Until Beta File Sizes Are Known

The BS upload front door is currently 10MB. If beta legal users upload court bundles or long evidence PDFs, presigned S3 upload becomes MVP foundation. If early users mainly upload small contracts, this can remain a near-term enhancement.

### P0 / P1 / Deferred Split

| Tier | Scope | Rationale |
|------|-------|-----------|
| P0 | Current-state doc, stale-doc quarantine, minimal README | Prevents future-agent drift without runtime risk |
| P1 | Completed: MongoDB primary store failure is fatal for default-mode completion; worker config aligns with OpenAI runtime reality; parser/provider guardrails are explicit | Closes trust drift with small, reviewable changes |
| P2 | Partially completed: local gate dry-run path exists; stored chunk metadata includes provider/dimensions | Improves confidence and future Bedrock readiness without flipping runtime providers |
| Deferred | Presigned upload, FP playbook promotion, steering updates, vertical parser injection, subscription-tier defensive gate enforcement, automated DLQ recovery | Requires product timing or broader governance decision |

---

## 12. Anti-Pattern Learning and Next-on-Touch

This section converts the verified gaps into a lean improvement loop. It does not authorize broad rewrites, and it is not a ceremony checklist. It tells future agents what not to copy, what to fix when touched, and what standard the touched area should move toward when the fix is proportional to the task.

| Anti-pattern | Why It Matters | Current State | Next-on-Touch Standard |
|--------------|----------------|---------------|------------------------|
| Stale repo-root docs presented as runtime truth | Future agents build against ghost architecture instead of live code | Root stale docs have been quarantined; root README is now minimal and points here | Keep service roots minimal. Long-form FP truth belongs under `ominsights-docs/document-processing/` unless explicitly promoted to `.ai-playbooks/` |
| Status says `completed` before retrieval readiness is guaranteed | Users and downstream systems trust a state that may be false | Closed for the current MongoDB primary path: primary write failure is fatal; secondary stores remain explicitly non-fatal | Keep default-mode `completed` tied to the authoritative retrieval store. If the authoritative store changes, update tests and docs in the same pass |
| Config says one embedding reality while runtime uses another | Mixed embedding spaces silently break search | Closed for FP worker defaults: YAML now names OpenAI `text-embedding-3-small`/1536; env overrides remain supported | Config, env, stored metadata, and MCP query embeddings must agree. Provider changes require a deliberate reindex plan |
| Vertical-specific config exists but is not wired | Agents assume vertical behavior works because YAML says it exists | Legal parsing instruction is loaded from YAML but not passed into parsing | Do not add more vertical parsing promises until the parser receives per-document or per-vertical instructions |
| Defensive limits are defined but unused | Plan and tier drift can reappear if BS and FP assumptions diverge | BS enforces plan checks before upload; FP gate only enforces vertical limits | Keep BS as user-facing quota owner; add FP tier checks only as defensive processing safeguards, not as a second product-policy source |
| Local dev bypasses the gate by default | Gate correctness is hard to test before deployment | `/process` still calls worker directly for fast iteration; `/gate-check` now dry-runs the production gate without SQS or status mutation | Use `/gate-check` or gate tests before changing duplicate, file-size, storage, existence, or rate-limit behavior |
| Broad exception handling hides retry classification | Failed work may not get the retry/dead-letter behavior the code shape implies | Closed for worker boundary: failed pipeline results are classified before Lambda batch response | Keep retry semantics visible at handler boundaries; new failure modes must be classified as retryable or non-retryable |
| Vertical fallback defaults to `legal` | Core FP behavior leaks a domain-specific default | Closed for gate and pipeline fallback; missing vertical now resolves to `all` in gate and `default` in pipeline index fallback | Keep all future fallback behavior neutral; domain-specific behavior must come from explicit message/config |
| Timestamp debt is copied forward | Naive datetimes spread into records and comparisons | Touched FP timestamp paths now use timezone-aware UTC; any untouched future timestamp code must keep that standard | Use timezone-aware UTC timestamps (`datetime.now(timezone.utc)`) when touching timestamp code |
| Upload transport limit is mistaken for processing capacity | Legal users may hit BS upload limits before FP's larger file gate matters | BS route reads configured size default; UI still has a 10MB client cap; FP legal gate allows larger files | Keep UI -> BS -> FP ownership. If beta files exceed 10MB, evolve the transport to presigned S3 upload instead of exposing FP directly |
| Local storage path drift | BS writes raw bytes and FP reads raw bytes from different process working directories if local paths are relative | Closed for the shared local runner: `start_all.sh` sets `FILE_STORAGE_TYPE=local` and an absolute shared `LOCAL_UPLOAD_DIR` | Keep local/prod storage split explicit. Production S3 belongs in CDK/env; local raw artifacts belong in one shared local directory |
| Historical orphan/stuck document state | Old chunks or stuck documents can confuse support/debugging even after current code is fixed | Manual audit found older orphan chunks and one stale `processing` document | Add a bounded admin cleanup/recovery script before production hardening signoff; do not hand-delete from app code or hide the residue in docs |
| No completion event for downstream source ledgers | Legal matter briefs may stay `evidence_pending` until a lazy read reconciles document status and chunk count | FP updates document status but emits no callback/event to BS today | When touching worker completion or callback/event wiring, emit a BS-authenticated processing completion/failure event; BS Legal reconciles linked matter source ledgers and decides brief-source status |
| Accepted format/parser drift | Users can upload a format the current secure parser cannot reliably parse | Closed for current path: `.doc` is rejected; broader formats remain deferred | Re-enable `.doc` or broader formats only with capable parser and scan/quarantine decisions |
| Delete race against in-flight worker | A slow worker can recreate searchable chunks or processed artifacts after user delete | Closed with write-time existence checks, vector rollback, and processed-reference rollback | Keep periodic orphan cleanup for historical residue and rare failure windows |
| Missing chunk restore artifact | Mongo chunk loss requires re-chunk/re-embed even when same embedding contract remains valid | Closed for default mode: `chunks.jsonl` is written and deleted via processed-prefix cleanup | Treat `chunks.jsonl` as DR only, not a second retrieval store |
| Format expansion without scan/quarantine | Broad Office/image uploads increase malware/parser exploit surface | No scan step today because broad formats are not accepted | Before accepting images/PPTX/XLSX in prod, add an explicit quarantine/scan decision |
| Versioned S3 delete semantics | Legal delete may hide but not purge old object versions | Closed for user-delete path: raw and processed versions are purged | Decide lifecycle/audit/KMS policy before real prod bucket operation |

---

## Changelog

| Date | What | Why |
|------|------|-----|
| 2026-05-06 | Initial current-state observation | FP had no authoritative documentation; stale docs were actively misleading |
| 2026-05-06 | Tightened status guarantees, stale-doc warnings, retry gap, and lean strategy frame | Principal-engineer review found current-state precision and sequencing gaps |
| 2026-05-06 | Added anti-pattern learning and next-on-touch standards | Global agent strategy now treats FP as a compounding improvement surface instead of a frozen legacy pattern to copy |
| 2026-05-06 | Clarified proportional fix-on-touch guidance | FP governance should guide real engineering judgment without forcing over-restrictive process or unnecessary rewrites |
| 2026-05-06 | Recorded P1 trust-fix implementation | Primary MongoDB chunk-index failures are now fatal, FP embedding config reflects OpenAI runtime truth, and touched timestamp debt was removed |
| 2026-05-06 | Closed neutral vertical fallback debt | Production gate now falls back to `all` instead of `legal`, matching the vertical-agnostic shell contract |
| 2026-05-06 | Recorded provider guardrails, parser selection, stored embedding metadata, and local gate-check | Captures the implementation path for future Bedrock/prod readiness without changing current OpenAI runtime behavior |
| 2026-05-07 | Recorded local storage alignment from live QA | Browser/API testing found local BS uploads were trying S3 and FP/BS local paths could diverge; `start_all.sh` now keeps local raw artifacts on one absolute shared path |
| 2026-05-07 | Recorded browser/Mongo upload and delete QA plus historical residue | Real Chrome upload proved the async state transition and UI polling need; Mongo audit found no current chunk-count drift but did find older orphan/stuck data needing an admin recovery task |
| 2026-05-07 | Closed processing dedup, invalid embedding, provider timeout, and prod FP guardrail gaps | BS trigger dedup is now per document/action, FP fails empty/mismatched embeddings before storage, provider calls have explicit timeouts below Worker Lambda timeout, and prod CDK pins provider/parser runtime guardrails |
| 2026-05-07 | Added local-vs-production environment reference | Documents the adapter swaps, trigger split, config switches, and missing-ENVIRONMENT default so future local/prod debugging does not rely on memory |
| 2026-05-10 | Closed worker retry classification gap | Failed pipeline results now preserve retryable/non-retryable semantics for Lambda SQS partial retry handling |
| 2026-05-12 | Added FP playbook pointer and prod-entry gap records | `.ai-playbooks/fp-playbook.md` is now the operating law; `.doc`, in-flight delete, chunk DR artifact, format-scan, and S3 versioned-delete decisions are recorded as phase-gated gaps. |
| 2026-05-12 | Recorded code-level prod-readiness closures | `.doc` rejection, in-flight delete defense, `chunks.jsonl`, S3 version purge, parser/embedding guardrails, MCP mismatch guard, and per-step duration logs are now live implementation truth; broader format support, scan/quarantine, lifecycle policy, and scheduled canary cadence remain deliberate deferrals. |
| 2026-05-12 | Closed failure rollback and Bedrock-first prod-entry drift | FP rolls back vector/reference artifacts on generic pre-completion failure, BS delete fails closed if chunk cleanup fails, and prod-entry SSM/CDK now aligns to Bedrock Titan 1024d before first real data. |
| 2026-05-12 | Recorded live E2E production-readiness fixes | Live local BS/FP/Mongo validation found and closed OpenAI request batching, partial chunk visibility before Ready, primary publish-count enforcement, staged-chunk delete cleanup, empty-upload zombie state, local multipart logging, and Makefile CDK Python drift. |
| 2026-05-20 | Recorded legacy FP cleanup | Removed stale SAM/zip packaging, old `src`/`di` compatibility paths, unused config validator, and one-use Bedrock repository wrapper so the runtime map contains only active Lambda, bootstrap, factory, and pipeline paths. |
| 2026-05-21 | Recorded FP service-split refactor | Protocols moved to `contracts/`, provider/client integrations moved to `adapters/`, Mongo chunk/status persistence moved to `repositories/`, and the pipeline split into a readable processor plus focused processing collaborators. |
| 2026-05-29 | Recorded missing FP completion event for Legal source-ledger reconciliation | Legal linked documents can become searchable after linking; future FP completion/failure events should notify BS so Legal can move source-ledger status without waiting for lazy reads. |
