# Document Upload & Processing Flow — Local vs Production

> Side-by-side reference for the complete document lifecycle.
> Last updated: 2026-05-12 for current-runtime corrections; originally created March 2026
> **Status:** Partially superseded. Use `FILE_PROCESSING_CURRENT_STATE.md` as the authoritative current-runtime truth.

## Current-State Warning

This document is useful as a flow companion, but parts of it predate the May 2026 runtime verification. In particular, local/default development remains OpenAI-friendly while the production-entry stack now pins Bedrock Titan v2 before first real data; S3 Vectors is disabled/stubbed unless explicitly enabled; and MCP `document_search` reads MongoDB `business-service.document_chunks`. Treat any claims about a different production embedder, S3 Vectors being active, or MCP reading S3 Vectors as historical unless re-verified in live code and infra.

---

## 1. High-Level Flow

```
LOCAL:
┌──────────────┐     ┌──────────────────┐  HTTP POST  ┌──────────────────────┐
│  Angular UI  │────▶│ Business Service  │────────────▶│  File Processing     │
│  (upload)    │     │  (port 8005)      │             │  (port 8002)         │
└──────────────┘     └──────────────────┘             └──────────────────────┘

PRODUCTION:
┌──────────────┐     ┌──────────────────┐     ┌────────────┐     ┌────────────┐     ┌──────────────┐
│  Angular UI  │────▶│ Business Service  │────▶│ Input SQS  │────▶│  Router    │────▶│ Worker SQS   │
│  (upload)    │     │  (Lambda)         │     │            │     │  Lambda    │     │  (FIFO)      │
└──────────────┘     └──────────────────┘     └────────────┘     │  (gate)    │     └──────┬───────┘
                                                                  └────────────┘            │
                                                                                            ▼
                                                                                   ┌──────────────┐
                                                                                   │   Worker     │
                                                                                   │   Lambda     │
                                                                                   │  (pipeline)  │
                                                                                   └──────────────┘
```

---

## 2. Step-by-Step: What Happens When a User Uploads

### Step 0 — UI sends file

| | Local | Production |
|---|---|---|
| Endpoint | `POST /api/v1/businesses/me/documents` | Same |
| Auth | JWT Bearer token | Same |
| Validation | PDF/DOC/DOCX/TXT, max 10 MB | Same |
| Code | `api/v1/user/documents/document_routes.py → upload_document()` | Same |

The Angular UI sends a multipart form upload. The route reads the file bytes, validates type and size, then hands off to `DocumentService.upload_document()`.

---

### Step 1 — Business Service stores the raw file

| | Local | Production |
|---|---|---|
| Storage backend | Local disk | AWS S3 |
| Config flag | `FILE_STORAGE_TYPE=local` | `FILE_STORAGE_TYPE=s3` |
| Storage path | `{LOCAL_UPLOAD_DIR}/documents/{business_id}/{doc_id}.pdf` | `s3://ominsights-documents/documents/{business_id}/{doc_id}.pdf` |
| URL returned | `/uploads/documents/{business_id}/{doc_id}.pdf` | `https://ominsights-documents.s3.ap-south-1.amazonaws.com/documents/...` |
| Code | `DocumentService._upload_to_local()` | `DocumentService._upload_to_s3()` |

The `DocumentService` in BS checks `settings.file_storage_type` and routes to either local disk or S3. The raw file is stored as-is (no processing yet).

---

### Step 2 — Business Service creates MongoDB document record

| | Local | Production |
|---|---|---|
| Database | `business-service` (Atlas) | `business-service` (Atlas) |
| Collection | `documents` | `documents` |
| Initial status | `"uploaded"` | `"uploaded"` |

**Same in both modes.** The document record is:

```json
{
  "_id": "doc_a1b2c3d4e5f6",
  "document_id": "doc_a1b2c3d4e5f6",
  "business_id": "biz_xxx",
  "filename": "contract.pdf",
  "storage_key": "documents/biz_xxx/doc_a1b2c3d4e5f6.pdf",
  "mime_type": "application/pdf",
  "size_bytes": 45000,
  "url": "/uploads/documents/...",
  "status": "uploaded",
  "created_at": "2026-03-21T...",
  "updated_at": "2026-03-21T..."
}
```

---

### Step 3 — Business Service triggers File Processing

| | Local | Production |
|---|---|---|
| Mechanism | HTTP POST to FP service (background thread) | SQS → Router Lambda → SQS → Worker Lambda |
| Code (BS side) | `document_processing_trigger.py → httpx.post("http://localhost:8002/process")` | BS publishes to Input SQS queue |
| Code (FP side) | `app.py → POST /process → WorkerService.process_record()` | Router validates → forwards to Worker SQS → Worker Lambda processes |
| Latency | ~5-30s (parsing + embedding) | ~500ms-2s (SQS + Router + SQS + Worker cold start) + processing |

**Local mode**: BS sends an HTTP POST to FP running on port 8002 in a background thread. BS has zero knowledge of FP internals — it just sends the same JSON payload it would put on SQS. The upload response returns immediately to the user.

**Production mode** (two-Lambda architecture):

```
BS → SQS (Input Queue) → Router Lambda → SQS (Worker Queue) → Worker Lambda
         batch=10              256 MB, 30s       FIFO            1024 MB, 5min
```

1. BS publishes an SQS message to the Input Queue
2. **Router Lambda** (lightweight gate) picks it up and runs validation:
   - Duplicate detection (already processing/completed?)
   - File size within vertical limits
   - Storage quota not exceeded
   - Document count limit OK
   - File exists in S3
   - Rate limiting (max concurrent per user)
3. If all checks pass → forwards message to Worker SQS (FIFO, grouped by `business_id`)
4. If checks fail → message is skipped/rejected (logged, not forwarded)
5. **Worker Lambda** picks up from Worker SQS and runs the 7-step pipeline

The Router exists to fail fast and cheap — validation in a 256 MB Lambda instead of wasting a 1024 MB Worker invocation on invalid messages.

The SQS message / fake record body looks like:
```json
{
  "action": "parse",
  "document_id": "doc_a1b2c3d4e5f6",
  "user_id": "user_xxx",
  "business_id": "biz_xxx",
  "filename": "contract.pdf",
  "mime_type": "application/pdf",
  "s3_bucket": "local",
  "s3_key": "documents/biz_xxx/doc_a1b2c3d4e5f6.pdf",
  "file_size": 45000,
  "vertical": "legal"
}
```

---

### Step 4 — Pipeline Step 1: Download raw file

| | Local | Production |
|---|---|---|
| Adapter | `LocalStorageAdapter` | `S3Adapter` |
| Selection | `ENVIRONMENT=local` in WorkerContainer | `ENVIRONMENT=dev/prod` |
| Call | `object_storage.get_object(bucket, key)` → reads from disk | `object_storage.get_object(bucket, key)` → reads from S3 |
| Base dir | `LOCAL_UPLOAD_DIR` (BS uploads folder) | N/A (S3 bucket) |

The pipeline code is identical — it calls `self.object_storage.get_object()`. The Worker composition root swaps the adapter based on `ENVIRONMENT`.

---

### Step 5 — Pipeline Step 2: Parse document → Markdown

| | Local | Production |
|---|---|---|
| Parser | `auto`: LlamaParse if credentials exist, otherwise BasicTextParser | Current CDK pins `PARSER_PROVIDER=basic_text` |
| Fallback | BasicTextParser | No secret-presence fallback in current prod CDK |
| Output | Markdown text | Markdown text |
| Cost | Local/dev parser cost depends on selected provider | Current secure prod default avoids hosted parser API cost/data egress |

The pipeline calls `ParserProtocol.parse()` in both modes. The selected parser differs by DI/config. Local/dev may use LlamaParse for test data and iteration speed. Current production CDK pins `basic_text` so confidential client documents do not leave the approved boundary because a LlamaParse secret exists.

---

### Step 6 — Pipeline Step 3: Chunk text

| | Local | Production |
|---|---|---|
| Chunker | `DocumentChunker` (header-based strategy) | Same |
| Config | `max_chunk_tokens: 500, overlap_tokens: 50` | Same (from YAML) |
| Output | List of `DocumentChunk` objects | Same |

**Same in both modes.** Pure Python text processing, no external dependencies.

---

### Step 7 — Pipeline Step 4: Generate embeddings

| | Local | Production |
|---|---|---|
| Embedder | `OpenAIEmbedder` (text-embedding-3-small) by default | Bedrock adapter via `EMBEDDING_PROVIDER=bedrock` in the prod-entry CDK stack |
| Dimensions | 1536 | 1024 |
| Cost | OpenAI embedding pricing for test data | Bedrock Titan embedding pricing |
| API key | `OPENAI_API_KEY` env var | AWS Bedrock runtime permissions/endpoint |

**Same interface, different environment provider.** The pipeline calls the configured `embedder.embed_batch(texts)`. The Worker composition root provides OpenAI for local/default development and Bedrock when the prod-entry CDK sets `EMBEDDING_PROVIDER=bedrock`.

Note: If production changes providers or dimensions after real data exists, all affected documents need an explicit reindex.

---

### Step 8 — Pipeline Step 5: Store chunks + embeddings (Vector Store)

| | Local | Production |
|---|---|---|
| Primary index | `MongoChunkIndexRepository` | `MongoChunkIndexRepository` |
| Secondary store | None | `S3VectorsStore` registered, but disabled/stubbed by default |
| Database | `business-service` | `business-service` (see note below) |
| Collection | `document_chunks` | `document_chunks` |
| S3 Vectors | Disabled | Disabled unless `S3_VECTORS_ENABLED=true` is explicitly set |

**Local**: Only MongoDB. Chunks with embeddings are staged, then published into the `document_chunks` collection.

**Production**: MongoDB is the active retrieval store. `S3VectorsStore` is added in non-local mode, but the current root CDK stack does not set `S3_VECTORS_ENABLED`, so the adapter defaults to stub/no-op mode unless explicitly enabled.

Each chunk document in MongoDB looks like:
```json
{
  "_id": "chunk_doc_a1b2c3d4e5f6_0000",
  "document_id": "doc_a1b2c3d4e5f6",
  "user_id": "user_xxx",
  "business_id": "biz_xxx",
  "chunk_index": 0,
  "content": "Section 1: Agreement Terms\nThis agreement...",
  "content_length": 450,
  "start_char": 0,
  "end_char": 450,
  "heading": "Agreement Terms",
  "embedding": [0.0123, -0.0456, ...],  // length matches the environment embedding contract
  "embedding_model": "text-embedding-3-small",
  "document_filename": "contract.pdf",
  "vertical": "legal",
  "created_at": "2026-03-21T..."
}
```

**Database ownership note**: `document_chunks` is intentionally treated as part of the Business Service document data plane. File Processing is the delegated writer, and MCP Server is an approved read-only retrieval consumer. Do not move chunks into `mcp-server` unless a later design proves the migration is worth the churn.

---

### Step 9 — Pipeline Step 6: Write reference files

| | Local | Production |
|---|---|---|
| Storage | Local disk (via `LocalStorageAdapter`) | S3 (via `S3Adapter`) |
| Path | `{LOCAL_UPLOAD_DIR}/processed/{business_id}/{doc_id}/` | `s3://ominsights-documents/processed/{business_id}/{doc_id}/` |
| Files written | `extracted.md` + `metadata.json` | Same |

Two reference files are saved:
- `extracted.md` — the full parsed Markdown text (useful for reindex without re-parsing)
- `metadata.json` — processing metadata (doc_id, chunks_count, embedding_model, timestamp)

---

### Step 10 — Pipeline Step 7: Update document status

| | Local | Production |
|---|---|---|
| Database | `business-service.documents` | Same |
| Status | `"completed"` (or `"failed"`) | Same |
| Fields updated | `status`, `chunks_count`, `processed_at` | Same |

**Same in both modes.** The pipeline updates the original document record:
```json
{
  "status": "completed",
  "chunks_count": 12,
  "processed_at": "2026-03-21T...",
  "processing_error": null
}
```

---

## 3. Where Everything Lives — Storage Map

### Raw Files (original uploads)

| | Local | Production |
|---|---|---|
| Location | `~/Om_Projects/om-insights-business-service/uploads/documents/` | `s3://ominsights-documents/` |
| Path pattern | `documents/{business_id}/{doc_id}.pdf` | Same |
| Written by | Business Service (`DocumentService`) | Same |
| Read by | File Processing (pipeline Step 1) | Same |

### Parsed Markdown + Metadata (reference copies)

| | Local | Production |
|---|---|---|
| Location | Same local dir as raw files | `s3://ominsights-documents/` |
| Path pattern | `processed/{business_id}/{doc_id}/extracted.md` | Same |
| Written by | File Processing (pipeline Step 6) | Same |
| Purpose | Reindex without re-parsing, debugging | Same |

### Document Records (metadata)

| | Local | Production |
|---|---|---|
| Database | `business-service` (MongoDB Atlas) | Same |
| Collection | `documents` | Same |
| Written by | Business Service | Same |
| Updated by | File Processing (status updates) | Same |

### Chunks + Embeddings

| | Local | Production |
|---|---|---|
| Primary | `business-service.document_chunks` (MongoDB) | Same |
| Secondary | None | `S3VectorsStore` present but disabled/stubbed by default |
| Written by | File Processing (pipeline Step 5) | Same |
| Queried by | MCP Server (`document_search` tool) reads MongoDB `document_chunks` | Same |

---

## 4. Adapter Swap Summary

The pipeline code (`DocumentProcessor.process()`) is 100% identical between local and prod. Only the infrastructure adapters change, selected by `ENVIRONMENT` env var in `WorkerContainer`:

| Component | Local Adapter | Prod Adapter | Interface |
|---|---|---|---|
| File storage | `LocalStorageAdapter` | `S3Adapter` | `get_object()`, `put_object()` |
| Embeddings | `OpenAIEmbedder` | `OpenAIEmbedder` in the current CDK stack; Bedrock adapter exists behind provider switch | `embed_batch()` |
| Chunk index | `MongoChunkIndexRepository` only | `MongoChunkIndexRepository` + disabled/stubbed `S3VectorsStore` by default | `ChunkIndexProtocol` |
| Queue trigger | HTTP POST to FP (port 8002) | SQS → Router Lambda (gate) → SQS → Worker Lambda | N/A (infra-level) |
| Parsing | `auto`/LlamaParse/BasicText from config | Current CDK pins BasicTextParser | `ParserProtocol` |
| Chunking | `DocumentChunker` | `DocumentChunker` | `ChunkerProtocol` |

---

## 5. Resolved Design Decisions

### 5a. Which database owns `document_chunks`?

**Decision**: Keep `document_chunks` in the `business-service` database as document data-plane records.

**Current state**: Written to `business-service` DB (FP's `MONGODB_DATABASE=business-service`).

**Rationale**: Business Service owns document metadata, lifecycle, projects, and tenant scoping. Chunks are a derived read model of uploaded documents, not executable MCP registry data.

**Approved access pattern**: FP writes chunks to `business-service.document_chunks`. MCP Server reads that collection through a read-only dependency for `document_search`. This keeps document data together while avoiding a disruptive pre-beta data migration.

### 5b. Caching parsed text and embeddings for reindex

**Current state**: `extracted.md` is already saved (Step 6). If we need to reindex (change chunking strategy, re-embed), we can skip LlamaParse and read from `extracted.md`.

**Missing**: Embeddings are not cached separately. If we change chunking but keep the same embedding model, we'd still need to re-embed.

**Phase-gated suggestion**: Add a `chunks.jsonl` file in Step 6 alongside `extracted.md` when entering real-prod scale and needing fast Mongo chunk restore:
```
processed/{business_id}/{doc_id}/
├── extracted.md       ← full parsed text (already exists)
├── metadata.json      ← processing metadata (already exists)
└── chunks.jsonl       ← chunk text + provenance + optional embeddings (NEW)
```

This enables:
- Re-parse skip: Read `extracted.md` instead of calling LlamaParse
- Re-embed skip: Read `chunks.jsonl` if live chunks are lost and the same embedding contract remains valid
- Full reindex: Only needed if embedding model changes

`chunks.jsonl` must be deleted with the document and must not become a second retrieval store.

Production storage note: the shared documents bucket is versioned. A normal delete can leave noncurrent versions of raw/processed artifacts unless the delete path or lifecycle policy handles versions explicitly. Treat version purge versus lifecycle retention as a first-real-document production gate.

### 5c. Embedding provider truth

Current local/default development remains OpenAI-friendly for test data. Production-entry CDK/SSM is Bedrock-first (`EMBEDDING_PROVIDER=bedrock`, Titan v2, 1024 dimensions) so the first real corpus does not require a later OpenAI-to-Bedrock reindex.

**Impact**: If either FP or MCP changes embedding provider/model independently, query vectors and stored vectors move into different embedding spaces and retrieval quality breaks. Any provider/model change should be treated as a reindex event.

**Action rule:** FP, MCP, shared SSM parameters, and Atlas `vector_index` dimensions must move together before any real production document enters the corpus.

---

## 6. What's Working vs What's Not

This table is a historical readiness snapshot, not a current production health check. It has been lightly updated for the May 2026 embedding/storage truth, but live deployment status still needs direct AWS/runtime verification before release decisions.

| Capability | Local | Prod |
|---|---|---|
| Upload via API | ✅ Working | ✅ Working (needs S3 bucket) |
| Upload via Angular UI | ✅ Ready (needs BS running) | ✅ Ready |
| File storage | ✅ Local disk | Defined by CDK/SSM; live bucket access not reverified here |
| Document record in MongoDB | ✅ Working | ✅ Working |
| Processing trigger | ✅ HTTP to FP (port 8002) | Defined by CDK/BS SQS trigger; live queue path not reverified here |
| PDF parsing | ✅ Working through selected local parser | Defined by `PARSER_PROVIDER`; current CDK pins `basic_text` |
| Text chunking | ✅ Working | ✅ Working |
| Embeddings | ✅ OpenAI default for local/dev test data | ✅ Bedrock Titan v2 in the prod-entry CDK/SSM stack |
| MongoDB chunk storage | ✅ Working | ✅ Working |
| S3 Vectors storage | ⬜ Disabled | ⬜ Registered but disabled/stubbed unless explicitly enabled |
| Reference file storage | ✅ Local disk | Defined by CDK/SSM; live bucket access not reverified here |
| Status update | ✅ Working | ✅ Working |
| MCP Server document_search | ✅ Code path exists, depends on MongoDB/index/API config | ✅ Code path reads MongoDB `document_chunks`, depends on deployed index/API config |
| Reindex from cache | ⬜ Not built yet | ⬜ Not built yet |

---

## 7. File Reference

| File | Service | Purpose |
|---|---|---|
| `api/v1/user/documents/document_routes.py` | BS | Upload endpoint, triggers processing |
| `services/document_service.py` | BS | File storage + MongoDB record |
| `services/document_processing_trigger.py` | BS | Local: direct call to FP |
| `config/settings.py` | BS | `file_storage_type`, `local_upload_dir` |
| `file_processor/processing/document_processor.py` | FP | 7-step processing pipeline |
| `file_processor/lambdas/worker/container.py` | FP | Worker composition root |
| `file_processor/factories/` | FP | Parser/embedder/object-storage/chunk-index selection |
| `file_processor/bootstrap/` | FP | Config overrides and startup guardrails |
| `file_processor/adapters/object_storage/local.py` | FP | Local disk adapter |
| `file_processor/repositories/mongo_chunk_index.py` | FP | MongoDB chunk writer |
| `file_processor/adapters/embeddings/openai.py` | FP | Local embeddings |
| `file_processor/adapters/object_storage/s3.py` | FP | Prod S3 adapter |
| `file_processor/adapters/vector_indexes/s3_vectors.py` | FP | Prod S3 Vectors adapter |
| `document_worker_config.yaml` | FP | Pipeline YAML config |

## 8. Changelog

| Date | What | Why |
|------|------|-----|
| 2026-05-21 | Updated FP file references after service-split refactor | Runtime paths now use `adapters/`, `repositories/`, factories, and `processing/document_processor.py` |
