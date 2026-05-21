# Document Processing End-to-End Requirements

| Field | Value |
|-------|-------|
| Status | Current implementation source of truth plus verified gaps |
| Last verified | 2026-05-12 |
| Audience | Product, engineering, AI agents, future maintainers |
| Feature owner | Cross-service: UI, Business Service, File Processing, MCP, Context Engine |
| Primary runtime truth | Live code as of 2026-05-12 |
| Related FP deep dive | `ominsights-docs/document-processing/FILE_PROCESSING_CURRENT_STATE.md` |

## 1. Purpose

Document Processing turns an uploaded business document into AI-usable evidence.

The user-facing promise is:

> A user uploads a document, sees it in their workspace, and can ask AI questions that retrieve relevant chunks from that document.

The current implementation does this through:

1. OmInsights UI uploads the file through Business Service.
2. Business Service stores raw bytes, creates document metadata, and triggers File Processing.
3. File Processing parses, chunks, embeds, and writes chunks to MongoDB.
4. MCP `document_search` retrieves those chunks.
5. Context Engine uses MCP results to answer user queries.

### 1.1 Fast Read Path

This is a long-term reference doc, so it is intentionally broader than a daily playbook.

For a 5-minute engineering read:

1. Read Section 3 for the current architecture decisions.
2. Read Section 17 for the requirement map and gap status.
3. Read Section 14 for current failure modes.
4. Read Section 19 for rollout order and MVP hardening strategy.

## 2. Non-Goals

This document does not describe a target rewrite.

It does not claim S3 Vectors is active as the primary retrieval store. Current retrieval uses MongoDB `document_chunks`.

It does not claim one provider is universally correct for every environment. Local/default File Processing remains OpenAI-friendly for test-data development, while PoA production is Bedrock-first through CDK/SSM before the first real corpus.

It does not replace service-specific playbooks. Use this as the end-to-end feature contract, then use service playbooks for implementation law.

## 3. High-Level Decisions

| Decision | Current State | Why It Matters |
|----------|---------------|----------------|
| UI calls Business Service only | Implemented | Browser never calls File Processing, Context Engine, MCP, S3, or MongoDB directly |
| Business Service owns upload and document lifecycle start | Implemented | Auth, tenant scope, plan checks, project assignment, and raw storage happen at the user-facing boundary |
| File Processing is a pure async worker | Implemented | FP has no user auth surface and only receives work from BS |
| Production uses Router Lambda then Worker Lambda | Implemented | Cheap validation is separated from heavy processing |
| Local dev calls FP over HTTP | Implemented | Local path is simpler, but bypasses the prod Router gate |
| MongoDB is the current retrieval store | Implemented | MCP reads `business-service.document_chunks` |
| S3 Vectors is disabled/stubbed unless explicitly enabled | Implemented | Future migration path exists, but it is not current retrieval truth |
| Embedding provider/model must be environment-aligned | Implemented via worker config/env and prod guardrail | Local FP/MCP use OpenAI-compatible test-data embeddings; PoA production FP/MCP use Bedrock Titan 1024d together |
| Embedding provider/model changes are cross-service changes | Required rule | FP indexing and MCP query-time embeddings must change together and require a reindex plan |
| Processing dedup identity is per document action | Implemented | Same filename+size uploads must still produce distinct worker messages |
| Vertical depth should be config-driven | Partially implemented | YAML exists, but some vertical parsing/chunking settings are not wired at runtime |

### 3.1 Lean Scalable Strategy

The strategy is MVP perfection, not theoretical perfection.

That means:

| Principle | What It Means Here |
|-----------|--------------------|
| Make user-visible promises true first | `Ready/completed` must not lie about searchability; deletes must not leave retrievable evidence behind |
| Preserve the service boundary | UI keeps calling BS only; presigned upload can change byte transport without making UI call FP |
| Prefer small trust fixes before structural redesign | Make MongoDB primary write fatal before redesigning the whole status model |
| Keep scale levers additive | Increase Lambda concurrency, add presigned upload, or add reindex triggers without changing the upload contract |
| Keep vertical depth data-driven | Add or tune vertical behavior through config, not per-vertical Python branches |
| Avoid both extremes | Do not build a new workflow service for this MVP; do not ignore silent correctness gaps because the happy path works |

Over-engineering signs:

- Adding a user-facing File Processing API.
- Migrating to S3 Vectors before MongoDB retrieval trust is fixed.
- Introducing a multi-state processing workflow before users need partial-success UX.
- Refactoring the folder structure without a behavior or maintainability payoff.

Under-engineering signs:

- Letting `completed` mean "attempted indexing" instead of "searchable" if future storage changes bypass the primary-store contract.
- Leaving delete cleanup undefined for retrievable chunks.
- Letting SQS/worker failures leave documents stuck with no alarm or recovery path.
- Keeping config/runtime drift hidden when a small fix would make reality obvious.

## 4. User-Facing Behavior

### 4.1 Documents Workspace

Users reach the feature from:

| UI Surface | Route / Component | Behavior |
|------------|-------------------|----------|
| Business workspace documents | `/my/business/documents`, `WorkspaceDocumentsComponent` | Lists all documents across projects, supports filename/project search, upload, document chat, delete |
| Business workspace projects | `/my/business/projects`, `WorkspaceProjectsComponent` | Lists projects with nested documents and opens upload modal scoped to a selected project |
| Legacy/owner business screen | `OwnerBusinessComponent` | Also uses document upload modal with optional project scope |
| Legal vertical | Legal matter screens | Can link already-uploaded documents to matters; upload still goes through generic document flow |

### 4.2 Upload Modal

Component: `om-insights-ui/src/app/shared/components/modals/document-upload-modal/document-upload-modal.component.ts`

Current behavior:

| Behavior | Current Implementation |
|----------|------------------------|
| File selection | Drag/drop or file picker |
| Multiple files | Supported; files upload sequentially |
| Allowed extensions | `.pdf`, `.docx`, `.txt` |
| Allowed MIME types | PDF, DOCX, text/plain |
| Max size | 10MB per file |
| Progress | Uses Angular `HttpEventType.UploadProgress` |
| Completion | Polls the BS document status endpoint after upload; shows Ready only after FP marks the document ready/completed/processed |
| Processing message | Shows explicit upload, queued/processing, ready, or failed state per file |
| Project assignment | Optional `projectId` input; when absent BS assigns the default General project |

Important current detail:

- The upload modal posts directly with `HttpClient` to `${environment.apiUrl}/businesses/me/documents`.
- `BusinessService.uploadDocument()` also exists, but the modal currently uses its own HTTP call.
- The UI hardcodes the same 10MB limit that BS enforces.
- Legacy `.doc` is rejected until a secure capable parser is wired and tested. This keeps BS/UI acceptance aligned with the current production `basic_text` parser path.
- Browser QA on 2026-05-07 verified the real local transaction has an async window where MongoDB shows `uploaded` before FP completes. The modal therefore treats HTTP 201 as "stored and processing started," not as retrieval readiness.

### 4.3 Document List Status Display

Component: `WorkspaceDocumentsComponent`

| Raw status | User label | User action |
|------------|------------|-------------|
| `ready`, `completed`, `processed` | Ready | Chat enabled |
| `uploaded` | Queued | Chat disabled |
| `processing`, `queued`, `pending` | Processing | Chat disabled |
| `failed`, `error`, unknown fallback | Needs attention / Unknown | Chat disabled |

Current note:

- After the P1 trust fix, default-mode `completed` requires the primary MongoDB chunk-index write and publish to succeed. If a Ready document is not retrievable, debug embedding-model alignment, MCP filters/indexes, or deleted/orphaned chunks rather than assuming FP swallowed the primary write failure.

### 4.4 Document-Scoped Chat

Component: `DocumentChatModalComponent`

Current behavior:

1. User clicks chat on a Ready document.
2. UI opens deterministic session `doc_chat_{documentId}`.
3. UI calls `QueryService.executeQuery()` with:
   - `filters.document_id`
   - `session_id`
   - `active_tools: ["document_search"]`
4. Business Service proxies the query to Context Engine.
5. Context Engine/MCP execute `document_search` against the scoped document chunks.

## 5. End-to-End Flow Diagrams

### 5.1 Upload and Processing

```mermaid
sequenceDiagram
    participant U as User
    participant UI as OmInsights UI
    participant BS as Business Service
    participant S3 as S3 or Local Storage
    participant MQ as SQS Queues
    participant R as FP Router Lambda
    participant W as FP Worker Lambda
    participant MDB as MongoDB

    U->>UI: Select files
    UI->>UI: Validate type and 10MB size
    UI->>BS: POST /businesses/me/documents
    BS->>BS: Auth, business scope, default project, entitlement
    BS->>S3: Store raw bytes
    BS->>MDB: Insert documents status=uploaded
    alt production
        BS->>MQ: Send input queue message
        MQ->>R: Router receives message
        R->>MDB: Gate duplicate/limit/rate checks
        R->>S3: Verify object exists
        R->>MDB: Set status=processing
        R->>MQ: Send worker FIFO message
        MQ->>W: Worker receives message
    else local
        BS->>W: POST http://localhost:8002/process in background thread
    end
    W->>S3: Download raw bytes
    W->>W: Parse, chunk, embed
    W->>MDB: Write document_chunks
    W->>S3: Write processed extracted.md and metadata.json
    W->>MDB: Set status=completed or failed
```

### 5.2 Ask AI Over Documents

```mermaid
sequenceDiagram
    participant U as User
    participant UI as OmInsights UI
    participant BS as Business Service
    participant CE as Context Engine
    participant MCP as MCP Server
    participant MDB as MongoDB document_chunks

    U->>UI: Ask about a document
    UI->>BS: POST /query with filters.document_id and document_search tool
    BS->>BS: Auth, business scope, entitlement
    BS->>CE: POST /v1/context-engine with trusted context
    CE->>MCP: Execute document_search
    MCP->>MDB: Vector/text/lexical/overview search by business_id and optional document_id
    MCP-->>CE: Search results with chunks and source metadata
    CE-->>BS: Answer with tools, sources, warnings
    BS-->>UI: Proxied AI response
```

### 5.3 Delete

```mermaid
sequenceDiagram
    participant UI as OmInsights UI
    participant BS as Business Service
    participant S3 as S3 or Local Storage
    participant MDB as MongoDB
    participant CE as Context Engine

    UI->>BS: DELETE /businesses/me/documents/{document_id}
    BS->>MDB: Verify document belongs to business
    BS->>S3: Delete raw object if storage_key exists
    BS->>S3: Delete processed extracted.md and metadata.json artifacts
    BS->>MDB: Delete document_chunks for business/document
    BS->>MDB: Delete documents record
    BS->>CE: Best-effort cache invalidation
```

Current delete behavior:

- `DocumentService.delete_document()` best-effort deletes raw storage, processed artifacts, and `document_chunks`, then deletes the `documents` record.
- Chunk cleanup failure is logged loudly but does not strand the user on a failed delete.
- `ProjectService.delete_project()` cascades through `DocumentService.delete_document()` when available, so project delete follows the same cleanup contract.
- Browser/Mongo QA on 2026-05-07 verified UI delete removed the QA document record, `document_chunks`, raw local file, and processed local folder.

## 6. Service Responsibilities

| Service | Owns | Must Not Own |
|---------|------|--------------|
| OmInsights UI | Upload UX, document list UX, document chat UX, client-side file type/size validation | Direct FP, MCP, CE, S3, MongoDB access |
| Business Service | Auth, tenant scope, upload endpoint, raw storage, document metadata, project assignment, entitlement, FP trigger, query proxy | Parsing, chunking, embeddings, vector search, AI orchestration |
| File Processing | Gate validation in prod, parsing, chunking, embeddings, vector/reference writes, document status updates | User auth, UI contract, plan product policy, AI answers |
| MCP Server | `document_search`, retrieval from `business-service.document_chunks`, result shaping | Upload lifecycle, document processing, prompt orchestration |
| Context Engine | Tool selection, MCP execution orchestration, answer generation, source propagation | File upload, chunk persistence, direct UI exposure |
| OmInsights Infra | SQS queues/DLQs, VPC, Lambda networking, SSM exports, alarm topic | Application-level status semantics |

## 7. API Contracts

### 7.1 Upload Document

Business Service route:

- Code route: `POST /me/documents`
- Effective user API path: `/businesses/me/documents`
- File: `om-insights-business-service/api/v1/user/documents/document_routes.py`

Request:

| Field | Type | Required | Notes |
|-------|------|----------|-------|
| `file` | multipart file | Yes | Supported PDF, DOCX, TXT |
| `project_id` | form string | No | If missing, BS assigns default General project |

Current validations:

| Validation | Current Rule |
|------------|--------------|
| Business exists | `current_user.business_id` required |
| File type | MIME or extension must match supported set |
| File size | `len(content) <= 10 * 1024 * 1024` |
| Entitlement | `check_entitlement(ActionKey.UPLOAD_DOCUMENT)` with upload size metadata |

Success response:

```json
{
  "success": true,
  "message": "Document uploaded successfully. Processing started.",
  "data": {
    "document_id": "doc_<12_hex>",
    "filename": "contract.pdf",
    "url": "https://... or /uploads/...",
    "size_bytes": 12345
  }
}
```

### 7.2 List Documents

Effective path: `GET /businesses/me/documents?page=1&page_size=20`

Response data:

```json
{
  "documents": [
    {
      "document_id": "doc_...",
      "filename": "contract.pdf",
      "mime_type": "application/pdf",
      "size_bytes": 12345,
      "url": "https://...",
      "status": "uploaded|processing|completed|failed",
      "created_at": "..."
    }
  ],
  "total": 1,
  "page": 1,
  "page_size": 20
}
```

### 7.3 Projects With Documents

Effective path: `GET /businesses/me/projects/with-documents?documents_limit=...`

Purpose:

- Primary UI list source for Documents and Projects views.
- Uses MongoDB `$lookup` from `projects` to `documents`.

Returned document fields:

| Field | Source |
|-------|--------|
| `document_id` | `documents.document_id` |
| `filename` | `documents.filename` |
| `size_bytes` | `documents.size_bytes` |
| `created_at` | `documents.created_at` |
| `status` | `documents.status` |

### 7.4 Document Filename Search

Effective path: `GET /businesses/me/documents/search?q=...`

Purpose:

- Searches document metadata by filename.
- This is not semantic content search.

Current filter:

- `business_id`
- `status in ["processed", "completed"]`
- filename regex

### 7.5 Parsed Content

Effective path: `GET /businesses/me/documents/{document_id}/parsed`

Current behavior:

1. Verifies document ownership.
2. Reads `processed/{business_id}/{document_id}/extracted.md` from S3/local storage.
3. If missing, falls back to joining chunks from `document_chunks`.

### 7.6 Delete Document

Effective path: `DELETE /businesses/me/documents/{document_id}`

Current behavior:

1. Verifies document ownership.
2. Deletes raw object from S3/local storage.
3. Deletes metadata document from `documents`.
4. Invalidates CE cache best-effort.

Current gap:

- Does not delete `document_chunks`.
- Does not delete `processed/{business_id}/{document_id}/extracted.md` or `metadata.json`.

### 7.7 Query Proxy

Effective path: `POST /query`

Purpose:

- UI calls Business Service, not Context Engine directly.
- BS injects trusted `business_id`, `user_id`, domain, and tier before proxying to CE.

Document-scoped query request from UI:

```json
{
  "request_id": "req_...",
  "business_id": "biz_...",
  "user_id": "user_...",
  "session_id": "doc_chat_doc_...",
  "query": "Summarize this document",
  "active_tools": ["document_search"],
  "filters": {
    "document_id": "doc_..."
  }
}
```

BS also resolves a single filename in `document_filenames` to a strict `filters.document_id` when possible.

### 7.8 File Processing Local API

Local-only paths:

| Path | Purpose |
|------|---------|
| `POST http://localhost:8002/process` | Worker-direct local processing path |
| `POST http://localhost:8002/gate-check` | Dry-run production gate validation without forwarding to Worker SQS or mutating status |

File: `om-insights-file-processing/app.py`

Purpose:

- `/process` wraps the request into an SQS-like record and calls `WorkerService.process_record()`.
- `/gate-check` builds the same `DocumentProcessingMessage` and calls `DocumentGate.validate_and_route(..., mark_processing=False)`.

### 7.9 File Processing SQS Message

Model: `DocumentProcessingMessage`

| Field | Required | Current Source |
|-------|----------|----------------|
| `schema_version` | Default `1.0.0` | BS prod trigger |
| `action` | Default `parse` | BS trigger |
| `document_id` | Yes | BS `DocumentService.upload_document()` |
| `user_id` | Yes | Auth user |
| `business_id` | Yes | Auth user |
| `filename` | Yes | Uploaded file |
| `mime_type` | Yes | Uploaded file |
| `s3_bucket` | Yes | BS storage settings |
| `s3_key` | Yes | BS `storage_key` |
| `file_size` | Yes | `len(content)` |
| `vertical` | Default `all` | `current_user.vertical` or `all` |
| `metadata` | No | Optional |
| `processing_mode` | Default `default` | Default unless caller sets `knowledge_base` |
| `idempotency_key` | No | Prod trigger uses `{document_id}:{action}` so same-name/same-size re-uploads still process independently |

## 8. Data Model and Storage

### 8.1 `documents` Collection

Collection owner:

- Business Service creates the record.
- File Processing updates processing fields.
- MCP reads it for scoping.

Current fields created on upload:

| Field | Meaning |
|-------|---------|
| `_id` | Same as `document_id`, e.g. `doc_<12_hex>` |
| `document_id` | Public document ID used across services |
| `business_id` | Tenant scope |
| `project_id` | Optional project assignment |
| `filename` | Original filename |
| `storage_key` | Raw object key `documents/{business_id}/{document_id}.{ext}` |
| `mime_type` | Uploaded MIME type |
| `size_bytes` | File size |
| `url` | S3 URL or local URL |
| `status` | `uploaded`, `processing`, `completed`, `failed` |
| `created_at` | Upload timestamp |
| `updated_at` | Last update timestamp |

Fields added/updated by FP:

| Field | Meaning |
|-------|---------|
| `chunks_count` | Number of chunks produced |
| `processed_at` | Processing completion timestamp |
| `processing_error` | Error string when failed |

### 8.2 Status Lifecycle

| Status | Who Sets It | Current Guarantee |
|--------|-------------|-------------------|
| `uploaded` | Business Service | Raw bytes are stored and metadata exists; processing has not started |
| `processing` | File Processing Router gate in prod | Gate passed and worker message was forwarded; local dev normally skips this state |
| `completed` in default mode | File Processing Worker | Parsed, chunked, embedded, primary MongoDB chunk-index write/publish succeeded, references were written, and status was updated. Secondary chunk indexes may fail non-fatally. |
| `completed` in `knowledge_base` mode | File Processing Worker | Parsed reference text exists; zero chunks is intentional |
| `failed` | File Processing Worker | Pipeline failed and `processing_error` is set |

### 8.3 `document_chunks` Collection

Collection owner:

- File Processing writes.
- MCP reads.
- Business Service reads for parsed-content fallback.

Current fields:

| Field | Meaning |
|-------|---------|
| `_id` | `chunk_{document_id}_{chunk_index:04d}` |
| `document_id` | Source document |
| `user_id` | Uploading user |
| `business_id` | Tenant scope |
| `chunk_index` | 0-based order |
| `content` | Chunk text |
| `content_length` | Character length |
| `start_char`, `end_char` | Source offsets |
| `page_number` | Optional page tag |
| `heading` | Optional heading |
| `embedding` | Vector list |
| `embedding_model` | Runtime embedder model |
| `document_filename` | Source filename |
| `document_type` | Optional metadata |
| `vertical` | Message vertical |
| `created_at` | Chunk write timestamp |

Current write behavior:

- `MongoChunkIndexRepository.store_vectors()` deletes existing chunks for the document, inserts new chunks under a non-queryable staging business id, and publishes them only after reference artifacts are durable.
- This keeps reprocessing idempotent while preventing tenant-visible partial chunks during the write path.

### 8.4 Raw and Processed Storage

| Artifact | Path |
|----------|------|
| Raw upload | `documents/{business_id}/{document_id}.{ext}` |
| Extracted Markdown | `processed/{business_id}/{document_id}/extracted.md` |
| Processing metadata | `processed/{business_id}/{document_id}/metadata.json` |

Local storage:

- Business Service writes under `settings.local_upload_dir` when `FILE_STORAGE_TYPE=local`.
- FP local adapter defaults to `../om-insights-business-service/uploads/documents` unless `LOCAL_UPLOAD_DIR` is set.

Production storage:

- Business Service writes raw bytes to S3.
- FP reads/writes through S3 adapter.

## 9. Processing Behavior

### 9.1 Production Gate

Router Lambda runs `DocumentGate` before forwarding to Worker.

Gate checks:

| Step | Behavior |
|------|----------|
| Duplicate | Reject missing doc, skip processing/completed docs unless reindex |
| File size | Compare message size to vertical limit |
| Storage limits | Aggregate current business document count and bytes |
| File exists | S3 `head_object` |
| Rate limit | Count `processing` docs for business |
| Success | Set `status=processing` and forward to Worker FIFO queue |

Current gaps:

- Local dev bypasses this path.
- Subscription tier limits exist in YAML but FP gate does not apply them.

Closed gap:

- Missing vertical defaults now fall back to neutral `all` in the production gate.

### 9.2 Worker Pipeline

This section summarizes the end-to-end contract. For file-by-file FP internals, use `ominsights-docs/document-processing/FILE_PROCESSING_CURRENT_STATE.md` as the deeper FP current-state reference.

Worker steps:

| Step | Behavior |
|------|----------|
| 1. Download | Read raw file bytes from S3/local adapter |
| 2. Parse | Local/dev auto mode uses LlamaParse if selected/credentialed, else BasicTextParser; prod CDK pins `PARSER_PROVIDER=basic_text` as the secure default |
| 3. Chunk | Header/paragraph/recursive chunking |
| 4. Embed | Current default OpenAI `text-embedding-3-small`; env overrides may select another configured provider/model |
| 5. Stage chunks | MongoDB is primary and fatal for default-mode completion; S3 Vectors is secondary/non-fatal unless explicitly promoted later |
| 6. Reference | Write `extracted.md`, `metadata.json`, and default-mode `chunks.jsonl` |
| 7. Publish/status | Publish staged chunks into tenant scope, then set `completed` or `failed` in `documents` |

Knowledge Base mode:

- `processing_mode="knowledge_base"` skips chunking, embedding, and chunk-index writes.
- It writes parsed reference text and marks completed with `chunks_count=0`.
- This is intentional for KB ingestion.

Current P1 behavior:

- `_write_to_chunk_indexes()` treats `chunk_indexes[0]` as the primary retrieval store.
- If MongoDB primary chunk write fails, the exception is re-raised and the document is marked `failed`.
- Secondary stores (`chunk_indexes[1:]`) remain non-fatal and log failures.
- `_embed_chunks()` validates provider output count, non-empty vectors, and consistent dimensions before storage.
- `knowledge_base` mode still skips chunking, embedding, and chunk-index writes.

## 10. Local vs Production Separation

| Concern | Local | Production |
|---------|-------|------------|
| Upload trigger | BS background thread calls `http://localhost:8002/process` | BS sends SQS input queue message |
| Gate | Bypassed | Router Lambda validates |
| Worker | FastAPI wraps WorkerService | Worker Lambda handler |
| Storage adapter | LocalStorageAdapter | S3Adapter |
| Raw artifact location | `start_all.sh` defaults BS and FP to the same absolute `om-insights-business-service/uploads/documents` directory | S3 bucket from CDK/env |
| Chunk indexes | MongoDB only | MongoDB plus S3VectorsStore |
| S3 Vectors | Not used | Registered, but disabled/stubbed unless `S3_VECTORS_ENABLED=true` |
| Embeddings | OpenAI by default | OpenAI by worker config/env; Bedrock only when `EMBEDDING_PROVIDER=bedrock` |
| MongoDB | Config/env selected database | CDK sets `MONGODB_DATABASE=business-service` |

Requirement:

- Pipeline code should stay environment-neutral.
- Environment branching should remain inside DI/adapters.
- Local dev exposes `/gate-check` so production gate behavior can be tested before deploy without forwarding to SQS.
- The local harness must keep BS raw-file writes and FP raw-file reads pointed at one shared absolute directory. A relative `./uploads/...` path is unsafe because each service resolves it from a different repo.

## 11. Infra and Scaling

### 11.1 Current Production Shape

| Component | Current Definition |
|-----------|--------------------|
| Input queue | Shared infra SQS standard queue from `OmInsightsMessagingStack` |
| Input DLQ | Exists in shared infra, 14-day retention by current config |
| Router Lambda | Docker image, 256MB, 30s, private subnets, SQS batch 10, max concurrency 10 |
| Worker queue | Shared infra SQS FIFO queue with content-based dedupe |
| Worker DLQ | Exists in shared infra, 14-day retention by current config |
| Worker Lambda | Docker image, 1024MB, 300s, private subnets, SQS batch 1, max concurrency 5 |
| Reindex Lambda | Docker image, 1024MB, 900s, no trigger in current FP stack |
| Secrets | MongoDB, OpenAI, LlamaParse from Secrets Manager/env |
| Network | VPC private subnets and shared Lambda security group |

Current observability gap:

- `OmInsightsObservabilityStack` currently has an alarm topic, Bedrock spend alarm, and placeholder dashboard.
- Input/worker DLQ alarms and a DLQ dashboard graph are implemented in shared observability. Richer FP processing, latency, error, and throttle panels are still P2.

PoA production deployment gate:

- Use [Document Processing PoA Production Readiness Runbook](./DOCUMENT_PROCESSING_POA_PROD_READINESS_RUNBOOK.md) before the first real document. This feature document describes what the system must do; the runbook describes the Atlas/AWS/secrets/index/alarm/smoke-test contract that must be executed before production usage.

### 11.2 Scaling Levers

| Scaling Pressure | Current Lever | Structural Redesign Needed? |
|------------------|---------------|-----------------------------|
| More uploads | Increase Router/Worker SQS event source concurrency | No |
| More processing throughput | Increase Worker concurrency and/or memory | No |
| Large files | Add presigned S3 upload through BS | No; additive transport change |
| Long processing time | Route to longer-timeout path such as Reindex/LargeDoc worker | Possibly new trigger/routing, not UI->FP |
| Retrieval cost/scale | Future S3 Vectors migration | Migration, not current runtime |
| Embedding cost | Provider/model decision plus reindex | Requires controlled reindex plan |

### 11.3 Current Concurrency Behavior

| Layer | Current Behavior | Why It Matters |
|-------|------------------|----------------|
| UI upload modal | Multiple selected files upload sequentially | The browser does not fire all uploads at once from the current modal |
| BS trigger | Each uploaded document gets its own processing trigger | Upload acknowledgement and processing are decoupled |
| Router Lambda | SQS batch size 10, max concurrency 10 | Cheap validation can handle bursts |
| Worker queue | FIFO queue, `MessageGroupId=business_id` | Documents for the same business are processed in order by message group |
| Worker Lambda | SQS batch size 1, max concurrency 5 | Different businesses can process in parallel; one business with 50 uploads is intentionally conservative and may process sequentially |

Current interpretation:

- This is a safe MVP default because it avoids same-tenant ordering surprises and keeps worker load predictable.
- If bulk uploads become common, the scale lever is to shard FIFO message groups more granularly, for example by `business_id/project_id` or another measured partition, not to let the UI call FP directly.

## 12. Dependencies and Config

### 12.1 External Dependencies

| Dependency | Used By | Purpose |
|------------|---------|---------|
| MongoDB Atlas | BS, FP, MCP | `documents`, `projects`, `document_chunks`, sessions, business data |
| S3/local storage | BS, FP | Raw and processed document artifacts |
| SQS | BS, FP | Production async processing |
| LlamaParse | FP | Optional/dev parser; current prod CDK pins `PARSER_PROVIDER=basic_text` unless deliberately changed |
| OpenAI embeddings | FP, MCP | Chunk and query embeddings |
| Context Engine | BS query proxy, BS cache invalidation | AI orchestration and cache invalidation |
| MCP Server | CE | Document search tool execution |

### 12.2 Key Config and Env Vars

| Area | Key Config |
|------|------------|
| UI | `environment.apiUrl` |
| Local harness | `start_all.sh` sets `ENVIRONMENT=local`, `FILE_STORAGE_TYPE=local`, and a shared absolute `LOCAL_UPLOAD_DIR` unless explicitly overridden |
| BS upload | `max_file_size_mb`, `file_storage_type`, `s3_bucket_name`, `local_upload_dir` |
| BS upload size | Upload route reads `settings.max_file_size_mb`; UI modal currently hardcodes the same 10MB client-side cap |
| BS trigger | `ENVIRONMENT`, `DOCUMENT_PROCESSING_INPUT_QUEUE_URL`, `S3_BUCKET_NAME` / `s3_bucket_name` |
| FP runtime | `ENVIRONMENT`, `MONGODB_URI`, `MONGODB_SECRET_NAME`, `MONGODB_DATABASE`, `S3_DOCUMENTS_BUCKET` |
| FP parsing | `PARSER_PROVIDER`, `ALLOWED_PARSER_PROVIDERS`, `LLAMAPARSE_API_KEY`, `LLAMAPARSE_SECRET_NAME`, `LLAMAPARSE_TIMEOUT_SECONDS` |
| FP embedding | `embedding.provider`, `embedding.model`, `embedding.dimensions`, `embedding.timeout_seconds`, `EMBEDDING_PROVIDER`, `REQUIRED_EMBEDDING_PROVIDER`, `REQUIRED_EMBEDDING_MODEL`, `REQUIRED_EMBEDDING_DIMENSIONS`, `OPENAI_EMBEDDING_MODEL`, `EMBEDDING_DIMENSIONS`, `EMBEDDING_TIMEOUT_SECONDS`, `OPENAI_API_KEY`, `OPENAI_API_KEY_SECRET_NAME`, `BEDROCK_MODEL_ID`, `BEDROCK_DIMENSIONS` |
| FP S3 Vectors | `S3_VECTORS_ENABLED`, `S3_VECTORS_BUCKET` |
| MCP embedding | `EMBEDDING_PROVIDER`, `MCP_EMBEDDING_PROVIDER`, `OPENAI_EMBEDDING_MODEL`, `MCP_OPENAI_EMBEDDING_MODEL`, `MCP_EMBEDDING_MODEL`, `EMBEDDING_DIMENSIONS`, `REQUIRED_EMBEDDING_PROVIDER`, `REQUIRED_EMBEDDING_MODEL`, `REQUIRED_EMBEDDING_DIMENSIONS`, `OPENAI_API_KEY` |

Current config status:

- `document_worker_config.yaml` now has an explicit OpenAI default block: provider `openai`, model `text-embedding-3-small`, dimensions `1536`.
- Prod-entry CDK/SSM sets `EMBEDDING_PROVIDER=bedrock`, `amazon.titan-embed-text-v2:0`, and 1024 dimensions, and also sets required provider/model/dimensions from shared SSM parameters to fail fast on accidental drift.
- Current prod CDK sets `PARSER_PROVIDER=basic_text` and `ALLOWED_PARSER_PROVIDERS=basic_text` so real legal documents do not leave AWS due to LlamaParse secret presence. LlamaParse remains available for local/dev or explicit non-prod use.
- MCP defaults to OpenAI `text-embedding-3-small` locally and now supports startup mismatch guards for required provider/model/dimensions. Prod CE/MCP CDK sets those values from the same FP SSM parameters.
- Residual risk: future Bedrock or model changes still require a coordinated FP/MCP/vector-index/reindex plan; the guardrail prevents accidental drift but does not perform migration.

## 13. Shell vs Vertical Depth

FP should follow the same OmInsights shell/depth pattern as UI and BS.

### 13.1 Agnostic Shell

The shell is vertical-neutral code:

| Shell Area | Files |
|------------|-------|
| Message model | `file_processor/models/document.py` |
| Gate | `file_processor/ingestion/gate.py` |
| Router service/handler | `file_processor/services/router_service.py`, `file_processor/lambdas/router/handler.py` |
| Worker service/handler | `file_processor/services/worker_service.py`, `file_processor/lambdas/worker/handler.py` |
| Pipeline | `file_processor/processing/document_processor.py` |
| Composition roots | `file_processor/lambdas/{router,worker,reindex}/container.py` |
| Contracts/adapters/repositories | `file_processor/contracts/`, `file_processor/adapters/`, `file_processor/repositories/` |

### 13.2 Vertical Depth

Vertical depth is data/config:

| Depth Area | Current Location |
|------------|------------------|
| File limits | `verticals_config.yaml` |
| Supported formats | `verticals_config.yaml` |
| Parsing instructions | `verticals_config.yaml` |
| Chunking settings | `verticals_config.yaml` |
| Vector index prefix | `verticals_config.yaml` |
| Subscription tier limits | `verticals_config.yaml` |

Current gaps:

- Legal parsing instruction exists but is not injected into LlamaParse at runtime.
- Per-vertical chunking settings exist but worker chunker uses global worker config.

Closed gap:

- Gate fallback no longer uses `legal`; missing vertical now resolves to neutral `all`.

Requirement:

- Do not add vertical-specific Python branches such as `if vertical == "legal"` for parsing behavior.
- Vertical behavior should be read from config and applied through the agnostic shell.

## 14. Failure Modes

| Stage | Current Failure Behavior | User/System Impact |
|-------|--------------------------|--------------------|
| UI file too large/type invalid | UI blocks file and shows toast | User cannot upload |
| BS no business | 404 `NO_BUSINESS` | User must register business |
| BS invalid type | 400 `INVALID_FILE_TYPE` | Upload rejected |
| BS file too large | 400 `FILE_TOO_LARGE` | Upload rejected |
| BS entitlement failure | `check_entitlement()` blocks request | Upload rejected by plan/storage rules |
| BS storage write failure | 500 `UPLOAD_FAILED` | No metadata/processing success returned |
| BS production trigger failure after raw storage/metadata insert | Caught by upload route and returned as 500 `PROCESSING_TRIGGER_FAILED`; route best-effort deletes the just-created document | User sees failure; cleanup is attempted so an unrecoverable uploaded zombie is not silently left behind |
| Local FP service down | BS local background thread logs connection error after upload success | User may see uploaded doc that never processes |
| Router invalid message | Non-retryable error | Message handled as failed batch item behavior |
| Router duplicate completed/processing | Skip | No worker run |
| Router file missing/too large/limits | Reject/requeue depending condition | Processing not started or retried |
| Worker parse empty | Marks failed | User sees Needs attention |
| Worker chunk empty | Marks failed | User sees Needs attention |
| Worker embedding exception or invalid empty/mismatched vectors | Pipeline catches and marks failed before storage | User sees Needs attention |
| Worker timeout/process crash | SQS retries the whole message, then DLQs after max receives | Document can remain `processing` because the killed worker may not update status |
| MongoDB chunk write exception | Primary store exception is fatal; document is marked failed | Ready/completed no longer lies about primary retrieval-store write success |
| Reference write exception | Outer pipeline catches, rolls back staged chunks/reference files, and marks failed | Failed default-mode docs should not leave searchable chunks |
| MCP query embedding failure | Skips vector search and falls back | Lower retrieval quality |
| MCP vector index failure | Falls back to text/lexical/overview | Search may still return results |
| Delete document | Best-effort deletes raw storage, processed artifacts, chunks, metadata, and CE cache | User delete no longer leaves retrievable chunks on the current path; cleanup failures are logged for audit |
| Delete during active processing | Normal delete cleanup cannot cancel an already-running Worker | FP now checks ownership/existence before store/reference/status writes and rolls back vectors/reference files if deletion is detected after writes |
| Accepted legacy `.doc` upload | BS/UI reject `.doc` | Re-enable only after a secure capable parser is wired and tested |
| Broader Office/image formats | Not accepted today | Do not add images/PPTX/XLSX/CSV without scan/quarantine and parser decision |
| Historical orphan chunks | Existing chunks can predate current delete cleanup behavior | Requires admin cleanup/audit job; do not infer current delete path is broken without checking timestamps |

## 15. Observability

Current logging:

| Service | Observability Present |
|---------|----------------------|
| UI | Toasts, local component state, upload progress, and document-status polling after upload |
| BS upload | Structured logs for upload, delete, CE proxy, trigger |
| BS query proxy | Logs duration, document_scoped flag, source/tool/warning counts, CE errors/timeouts |
| FP gate | Structured logs for gate checks, rejects, processing mark |
| FP worker | Step logs `[Step 0/7]` through completion/failure plus structured per-step duration fields |
| MongoDB chunk index repository | Logs delete existing chunks, staged insert count, and publish count |
| MCP document_search | Logs strategy, hit counts, score summaries, query hash/length |
| Infra | DLQs exist; alarm topic exists; input/worker DLQ alarms and dashboard graph exist; richer FP Lambda panels not implemented |

Needed production signals:

| Signal | Current Status |
|--------|----------------|
| Upload accepted count | Logged in BS |
| Processing completed/failed count | Logged in FP |
| FP latency by stage | Emitted as structured log fields; CloudWatch metric extraction/dashboard panels remain P2 |
| DLQ depth alarm | Implemented for input and worker DLQs in shared observability stack |
| Stuck `processing` age | Not implemented |
| Uploaded-without-processing recovery | Not implemented |
| False completed canary | Local upload/search/delete script exists; scheduled production canary remains P2 ops work |
| Delete chunk cleanup verification | Focused BS unit tests and 2026-05-07 browser/Mongo QA implemented; no production audit job yet |
| Historical orphan/stuck-document audit | Manual Mongo audit found 7 orphan chunk document IDs and 1 22-day stale `processing` document in older demo data |
| Embedding model mismatch alert | Startup guard implemented for FP and MCP when required provider/model/dimensions env vars are set; external alerting remains deploy/ops work |

## 16. Existing Automated Coverage

| Area | Current Coverage Found |
|------|------------------------|
| Business Service document/project delete | `om-insights-business-service/tests/test_document_service.py`, `tests/test_project_service.py` |
| Business Service processing trigger | `om-insights-business-service/tests/test_document_processing_trigger.py` |
| Business Service plan/storage enforcement | `om-insights-business-service/tests/business_mode/test_plan_enforcement.py` |
| MCP document search and vector-index config | `om-insights-mcp-servers/tests/executor/test_document_search.py`, `tests/test_create_vector_index_config.py` |
| CE document-search source handling | `om-insights-context-engine/context_engine/tests/test_mcp_response_sources.py` and related MCP client tests |
| File Processing | `file_processor/tests/test_pipeline_vector_store_contract.py`, `file_processor/tests/test_worker_container_embedding_config.py`, `file_processor/tests/test_gate_contract.py` |
| End-to-end upload-to-search canary | `om-insights-file-processing/scripts/canary_upload_search_delete.py` exists; it requires running BS/FP, auth token, and MongoDB access |

## 17. Requirement Map

| ID | Requirement | Current Status | Evidence |
|----|-------------|----------------|----------|
| DP-R1 | Browser must call Business Service, not FP/CE/MCP directly | Implemented | UI services use BS API paths |
| DP-R2 | BS must validate auth, business scope, type, size, project, and entitlement before processing | Implemented | `api/v1/user/documents/document_routes.py` upload route |
| DP-R3 | BS must store raw bytes and create `documents` metadata before triggering FP | Implemented | `DocumentService.upload_document()` |
| DP-R4 | Production FP must use Router Lambda gate before Worker Lambda | Implemented | FP CDK stack and `RouterService` |
| DP-R5 | Local FP must run the same worker pipeline | Implemented | `app.py` wraps `WorkerService.process_record()` |
| DP-R6 | Local dev must be able to exercise gate behavior | Implemented | FP local `POST /gate-check` dry-runs `DocumentGate` without SQS forwarding or status mutation |
| DP-R7 | Default-mode `completed` must mean searchable in authoritative retrieval store | Implemented | `processing/document_processor.py` re-raises primary `chunk_indexes[0]` failures, fails on empty/mismatched embeddings before storage, and publishes staged chunks only after reference artifacts are durable; `test_pipeline_vector_store_contract.py` covers primary/secondary/empty/KB and invalid embedding paths |
| DP-R8 | Knowledge-base mode may complete with zero chunks | Implemented | Pipeline skips chunk/embed/store for `knowledge_base` |
| DP-R9 | FP and MCP embedding provider/model must stay aligned | Implemented guardrail; migration still gated | FP stores `embedding_provider`, `embedding_model`, and `embedding_dimensions`; FP/MCP prod CDK set required provider/model/dimensions from shared SSM; MCP startup guard fails on mismatch |
| DP-R10 | Document delete must remove retrievable chunks | Implemented | `DocumentService.delete_document()` best-effort deletes raw file, processed artifacts, and `document_chunks`; tested in `test_document_service.py` |
| DP-R11 | Project delete must not orphan raw files/chunks | Implemented | `ProjectService.delete_project()` now cascades through `DocumentService.delete_document()` when available; tested in `test_project_service.py` |
| DP-R12 | Query-time retrieval must be business scoped | Implemented | MCP filters by `business_id` |
| DP-R13 | Document chat must be document scoped | Implemented | UI sends `filters.document_id`; BS can resolve filename scope |
| DP-R14 | DLQs must exist for production queues | Implemented in shared infra | `OmInsightsMessagingStack` creates input/worker DLQs |
| DP-R15 | DLQ alarms and FP service dashboard must exist before production hardening signoff | Partial | Shared observability now alarms on input/worker DLQ depth and adds a DLQ dashboard graph; richer FP Lambda/error/duration panels remain P2 |
| DP-R16 | Vertical behavior must be data/config-driven, not Python branches | Partial | YAML exists; neutral gate fallback is fixed, but parsing/chunking runtime wiring gaps remain |
| DP-R17 | Uploads over 10MB must have a product-approved path before legal beta if needed | Decision needed | UI and BS enforce 10MB; FP legal config allows 100MB |
| DP-R18 | Trigger failure after raw storage/metadata insert must not create unrecoverable zombie documents | Implemented | `upload_document()` now cleans up the just-created document on trigger failure; `test_user_document_upload_route.py` covers cleanup and cleanup-failure logging |
| DP-R19 | Worker timeout/DLQ path must surface failed or recoverable document state | Partial | DLQ alarms now surface stuck-risk events; no automated document status recovery/requeue policy yet |
| DP-R20 | Reindex must have an approved trigger before embedding model/provider migration | Future-gated gap | Reindex Lambda exists but has no trigger in current FP stack |
| DP-R21 | Upload file size must use one source of truth when the upload route is touched | Implemented for BS route | `upload_document()` reads `get_settings().max_file_size_mb`; UI still has its own client-side 10MB UX cap |
| DP-R22 | Bulk processing order/concurrency must stay explicit | Implemented as conservative MVP | Worker FIFO uses `MessageGroupId=business_id`; same-business bulk uploads may process sequentially |
| DP-R23 | Local upload storage must be shared by BS and FP without using production S3 | Implemented | `start_all.sh` defaults `FILE_STORAGE_TYPE=local` and `LOCAL_UPLOAD_DIR` to an absolute Business Service upload directory consumed by both services |
| DP-R24 | Same filename/size re-uploads must not be deduped away | Implemented | BS processing trigger now uses `{document_id}:{action}` as `idempotency_key`; `test_document_processing_trigger.py` covers same-name/same-size distinct documents |
| DP-R25 | Accepted file formats must match secure production parser capability | Implemented | BS/UI accept PDF, DOCX, and TXT; legacy `.doc` is rejected until a capable secure parser exists |
| DP-R26 | Deleted documents must not become searchable after in-flight worker completion | Implemented | FP checks document ownership/existence before writing chunks/reference/status and rolls back vectors/reference files if deletion is detected after writes |
| DP-R27 | Chunk-level DR artifact must be decided before real-prod scale | Implemented | Default-mode FP writes `chunks.jsonl` with chunk text/provenance/vectors beside `extracted.md` and `metadata.json` |
| DP-R28 | Format expansion must include a malware/quarantine decision | Future-gated before images/Office expansion | Current formats are limited; no scan/quarantine step exists |
| DP-R29 | Legal source text must remain canonical when using contextual retrieval | Future-gated quality rule | Current pipeline uses metadata headers for embedding only; future contextual retrieval must return original chunk text to users |
| DP-R30 | Delete semantics must account for S3 bucket versioning | Implemented for user delete; infra policy remains | BS S3 delete purges object versions for raw documents and processed prefixes; lifecycle/audit/KMS retention policy remains an infra decision |

## 18. Debugging Guide

### User says: "Upload succeeded but document never becomes ready"

Check in order:

1. BS logs for `Document uploaded`.
   - Local-only: if logs show `S3 upload failed` or `NoSuchBucket`, the local harness is not setting `FILE_STORAGE_TYPE=local` or is not running through `start_all.sh`.
2. BS trigger path:
   - Local: look for "FP service not running - start it on port 8002".
   - Prod: confirm SQS send to input queue.
3. `documents.status` in MongoDB.
4. Prod Router logs for gate reject/skip/requeue.
5. Worker logs for pipeline failure.
6. `processing_error` on the document.
7. DLQ depth in input/worker queues.

### User says: "Upload returned an error, but the document appears later"

Check in order:

1. BS upload logs around `UPLOAD_FAILED`.
2. Whether `DocumentService.upload_document()` already wrote metadata.
3. Whether production `trigger_document_processing()` failed after metadata insert.
4. `documents.status` for `uploaded` records older than the expected trigger window.
5. Raw storage object existence under `documents/{business_id}/{document_id}.{ext}`.

Current expected finding:

- Current route code best-effort deletes the just-created document when FP trigger fails after metadata creation. If a zombie appears, check cleanup failure logs and raw/object metadata timestamps.

### User says: "Document has been processing forever"

Check in order:

1. Worker Lambda logs for timeout, crash, or process termination.
2. Worker queue receive count and DLQ depth.
3. `documents.updated_at` and `status=processing` age.
4. Whether the message reached the worker DLQ after max receives.
5. Whether any manual recovery or requeue process exists for that document.

Current expected finding:

- DLQs exist, but no document-status recovery path was found for worker timeout/DLQ cases.

### User says: "Document says Ready but AI cannot find it"

Check in order:

1. `documents.status` and `chunks_count`.
2. Count chunks:
   - `document_chunks.count_documents({"document_id": doc_id, "business_id": business_id})`
3. Confirm chunks have `embedding` and `embedding_model`.
4. Confirm MCP embedding provider/model matches stored chunks.
5. Check MCP `document_search` logs for vector/text/lexical/overview hit counts.
6. Check BS query proxy logs for `document_scoped=True`, `tool_count`, `source_count`.

### User says: "Deleted document still appears in AI"

Check in order:

1. Confirm `documents` record is deleted.
2. Check raw object deletion in S3/local.
3. Count leftover chunks in `document_chunks`.
4. Clear/invalidate CE cache if stale answer references old chunks.

Current expected finding:

- Current delete code best-effort removes chunks, raw storage, processed artifacts, metadata, and CE cache. If chunks remain, treat it as a cleanup failure or older historical residue and run the orphan-chunk audit.

## 19. Rollout and Hardening Notes

MVP perfection means the first production slice should make the core promise trustworthy without prematurely rebuilding the platform.

In this feature, the core promise is:

> Uploaded documents that show as Ready are searchable, scoped to the right tenant/document, and removable when deleted.

The rollout order should therefore prioritize trust gaps and visibility gaps before broad architecture expansion.

### P1: Small Trust Fixes

Status: completed on 2026-05-06.

| Work | Why | Evidence |
|------|-----|----------|
| Make MongoDB primary chunk-index write fatal for default-mode completion | Closes false `completed` trust gap | `processing/document_processor.py`, `test_pipeline_vector_store_contract.py` |
| Align worker YAML defaults with OpenAI runtime truth | Reduces config/runtime drift | `document_worker_config.yaml`, `worker_container.py`, `test_worker_container_embedding_config.py` |
| Implement recovery rule for post-upload trigger failure | Prevents zombie `uploaded` documents after BS returns failure | `routes.py upload_document()`, `test_user_document_upload_route.py` |
| Store embedding provider/dimensions with chunks and processed metadata | Makes future mixed-corpus detection possible before Bedrock cutover | `processing/document_processor.py`, `repositories/mongo_chunk_index.py`, `test_pipeline_vector_store_contract.py` |

### P2: Verification and Local/Prod Confidence

| Work | Why |
|------|-----|
| Schedule upload-to-search canary | Manual/local script exists; scheduling proves the user promise continuously after real usage begins |
| Add richer FP dashboard panels | Makes Lambda errors, duration, throttles, and stage latency easier to see |
| Add stuck-processing detection or recovery | Makes worker timeout/DLQ outcomes visible to users/operators |
| Add orphan-chunk audit query/job | Finds cleanup failures that were logged and allowed to continue |

### Product Decision Needed

| Decision | Why |
|----------|-----|
| Are beta legal users expected to upload files over 10MB? | If yes, presigned S3 upload is MVP-scope transport work |

Presigned upload must preserve the same boundary:

- UI asks BS for upload authorization.
- UI may upload bytes directly to S3.
- BS still owns metadata, tenant scope, and FP trigger.
- UI still never calls FP.

### Deferred Until Measured Need

| Work | Why Deferred |
|------|--------------|
| Full status lifecycle redesign (`parsed`, `indexed`, `index_failed`) | Useful later, but P1 can make `completed` honest without changing every consumer |
| S3 Vectors as primary retrieval store | Migration path exists; MongoDB retrieval trust should be fixed first |
| Per-vertical parser classes | Would violate shell/depth unless a config-driven parser strategy is insufficient |
| Worker queue sharding beyond `business_id` | Only needed if same-business bulk uploads become a measured bottleneck |
| Reindex trigger | Needed before any post-real-data embedding/provider migration; not needed for the Bedrock-first fresh production corpus |
| Image/PPTX/XLSX support | Build only after user evidence and scan/parser decisions. Images likely come first for scanned legal docs. |
| Contextual retrieval v2 | Quality improvement after retrieval eval evidence; do not replace original legal text with generated summaries. |

### First-Real-Document Prod Gates

These are not "build now" tasks. They are gates before real legal production data:

| Gate | Why |
|------|-----|
| Prove `.doc` rejection during smoke | Avoid accepting files the secure prod parser cannot parse reliably |
| Prove in-flight delete write-time defense | Deleted legal docs must not reappear as searchable chunks |
| Run a `chunks.jsonl` restore drill before scale | Avoid expensive Mongo chunk rebuild surprises if fast restore matters |
| Keep hosted parser disabled unless approved | Legal data boundary matters more than parser convenience |
| Decide scan/quarantine before broader formats | Office/image expansion changes the threat model |
| Decide S3 lifecycle/audit/KMS retention policy | User delete purges versions; long-lived retention and cost policy still need infra approval |

## 20. File Ownership Map

| Area | Primary Files |
|------|---------------|
| UI upload modal | `om-insights-ui/src/app/shared/components/modals/document-upload-modal/document-upload-modal.component.ts` |
| UI documents view | `om-insights-ui/src/app/features/owner/business-workspace/views/workspace-documents/` |
| UI document chat | `om-insights-ui/src/app/shared/components/modals/document-chat-modal/` |
| UI query API | `om-insights-ui/src/app/core/services/query.service.ts` |
| UI business API | `om-insights-ui/src/app/core/services/business.service.ts` |
| BS upload/list/delete routes | `om-insights-business-service/api/v1/user/documents/document_routes.py` |
| BS document service | `om-insights-business-service/services/document_service.py` |
| BS document repository | `om-insights-business-service/repositories/document_repository.py` |
| BS processing trigger | `om-insights-business-service/services/document_processing_trigger.py` |
| BS query proxy | `om-insights-business-service/api/v1/user/query_routes.py` |
| FP local app | `om-insights-file-processing/app.py` |
| FP message models | `om-insights-file-processing/file_processor/models/document.py` |
| FP gate | `om-insights-file-processing/file_processor/ingestion/gate.py` |
| FP router/worker services | `om-insights-file-processing/file_processor/services/` |
| FP pipeline | `om-insights-file-processing/file_processor/processing/document_processor.py` |
| FP MongoDB chunk index repository | `om-insights-file-processing/file_processor/repositories/mongo_chunk_index.py` |
| FP config | `om-insights-file-processing/file_processor/config/` |
| FP CDK | `om-insights-file-processing/infra/stacks/file_processing_stack.py` |
| Shared queues/DLQs | `om-insights-infra/stacks/messaging_stack.py`, `ominsights_queue.py` |
| Shared DLQ alarms/dashboard | `om-insights-infra/stacks/observability_stack.py` |
| FP S3 Vectors adapter | `om-insights-file-processing/file_processor/adapters/vector_indexes/s3_vectors.py` |
| MCP document search | `om-insights-mcp-servers/mcp_server/executor/handlers/core/document_search.py` |
| MCP embeddings | `om-insights-mcp-servers/mcp_server/executor/embeddings.py` |
| MCP vector index script | `om-insights-mcp-servers/scripts/create_vector_index.py` |
| CE tool selection | `om-insights-context-engine/context_engine/client/mcp/tool_selector.py` |

## 21. Changelog

| Date | What | Why |
|------|------|-----|
| 2026-05-06 | Created end-to-end Document Processing requirements/source-of-truth doc | File Processing current-state doc covered FP internals; this pack connects product UX, BS upload, FP processing, MCP retrieval, CE query flow, infra, configs, and verified gaps |
| 2026-05-06 | Tightened lean/MVP strategy and added missing edge cases | Made over/under-engineering guardrails explicit; promoted trigger zombie, worker timeout/DLQ, reindex trigger, upload-size config drift, and bulk concurrency behavior into named requirements |
| 2026-05-06 | Added embedding contract rule to high-level decisions | Prevent future one-service embedding provider/model changes from silently breaking retrieval |
| 2026-05-06 | Closed P1 trust fixes in the requirement map | MongoDB primary store failures are fatal, FP embedding config matches OpenAI runtime truth, and BS trigger failures best-effort clean up created documents |
| 2026-05-06 | Closed FP gate vertical fallback gap | Missing vertical now falls back to neutral `all` instead of legal-specific behavior |
| 2026-05-06 | Closed delete cleanup and local gate confidence gaps; partially closed DLQ visibility and embedding-alignment guardrails | Document/project delete now removes chunks/artifacts, `/gate-check` exercises gate locally, shared infra alarms on DLQs, and vector-index creation is provider/dimension aware |
| 2026-05-07 | Recorded local storage alignment fix from browser/API QA | Local `start_all.sh` now keeps BS uploads and FP reads on the same local disk path instead of accidentally attempting S3 or divergent per-repo relative folders |
| 2026-05-07 | Recorded browser/Mongo upload-status QA and UI polling behavior | Real upload showed `uploaded -> chunks inserted -> completed`; UI now polls document status and treats `uploaded` as queued instead of Ready or Unknown |
| 2026-05-07 | Recorded historical Mongo cleanup residue | Manual Mongo audit found older orphan chunks and one stale `processing` document; current delete path is fixed, but an admin cleanup/recovery task is still needed for old data |
| 2026-05-07 | Closed processing dedup, invalid embedding, provider timeout, and prod FP guardrail gaps | BS trigger dedup is per document/action, FP fails invalid embeddings before storage, provider calls have explicit timeouts, and prod CDK pins provider/parser runtime guardrails |
| 2026-05-07 | Linked PoA production readiness runbook | First-real-document readiness depends on Atlas, AWS networking, secrets, indexes, alarms, and smoke proof, not only code correctness |
| 2026-05-12 | Added phase-gated prod-entry requirements | Captures accepted `.doc`, in-flight delete, chunk DR artifact, S3 versioned-delete, format scan/quarantine, and contextual retrieval/source-text rules without making them pre-prod implementation work |
| 2026-05-12 | Recorded prod-readiness implementation closures | `.doc` rejection, in-flight delete defense, default-mode `chunks.jsonl`, S3 version purge, FP/MCP embedding guardrails, and local canary script are now current implementation truth |
| 2026-05-12 | Closed prod failure-mode search leaks and provider PoA drift | BS delete now fails closed if retrievable chunk cleanup fails, FP rolls back chunks/reference artifacts on generic pre-completion failure, and prod-entry SSM/CDK is Bedrock Titan 1024d aligned. |
| 2026-05-21 | Updated FP runtime paths after service-split refactor | FP now uses `contracts/`, `adapters/`, `repositories/`, and `processing/document_processor.py`; chunk-index terminology replaces stale vector-store writer names |
