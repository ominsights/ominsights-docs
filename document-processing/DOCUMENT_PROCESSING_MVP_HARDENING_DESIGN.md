# Document Processing MVP Hardening Design

| Field | Value |
|-------|-------|
| Status | P1 implemented; core P2 trust/readiness items implemented; remaining P2 is scheduled visibility/ops hardening |
| Last updated | 2026-05-12 |
| Audience | Engineers, AI agents, maintainers implementing Document Processing hardening |
| Source requirements | `ominsights-docs/document-processing/DOCUMENT_PROCESSING_END_TO_END_REQUIREMENTS.md` |
| FP current-state reference | `ominsights-docs/document-processing/FILE_PROCESSING_CURRENT_STATE.md` |
| Design goal | Make the MVP document promise trustworthy without redesigning the platform |

## 1. Purpose

This design translates the Document Processing requirements into concrete implementation slices.

The requirements doc answers:

> What must be true for the feature?

This design answers:

> What code should change first, where should it change, and what does "done" mean?

The core MVP promise remains:

> Uploaded documents that show as Ready are searchable, scoped to the right tenant/document, and removable when deleted.

## 2. Scope

### In Scope

| Phase | Scope |
|-------|-------|
| P1 | Fix false `completed`, align embedding config truth, prevent post-upload trigger zombie documents |
| P2 | Add delete cleanup, upload-to-search canary script, local gate confidence, DLQ/stuck-processing visibility |
| Future-gated | Presigned upload, reindex trigger, richer status lifecycle, S3 Vectors primary migration, worker queue sharding, format expansion, contextual retrieval v2 |

### Non-Goals

This design does not introduce:

- A user-facing File Processing API.
- A direct UI to FP/S3/MCP/CE path.
- A new workflow runtime service.
- A full status lifecycle redesign.
- S3 Vectors as the primary retrieval store.
- Per-vertical parser classes.
- A folder-structure refactor.

Those items are deferred until measured need or a separate product decision.

## 3. Architecture Invariants

These must not change during implementation.

| Invariant | Design Rule |
|-----------|-------------|
| UI boundary | OmInsights UI calls Business Service only |
| BS ownership | Business Service owns auth, tenant scope, upload acceptance, metadata, project assignment, and trigger |
| FP ownership | File Processing owns parse, chunk, embed, vector write, processed reference files, and status update |
| MCP ownership | MCP owns retrieval from `document_chunks` |
| CE ownership | Context Engine owns orchestration and answer generation |
| Current retrieval store | MongoDB `document_chunks` is authoritative today |
| Secondary chunk index | S3 Vectors remains non-fatal until explicitly promoted |
| Embedding contract | FP indexing model and MCP query model must change together and require a reindex plan |
| Vertical depth | Vertical behavior is data/config-driven, not Python branches |

## 4. Design Summary

```mermaid
flowchart TD
    Req["Requirements DP-R7..DP-R22"] --> P1["P1 Trust Fixes"]
    P1 --> A["MongoDB primary write gates completed"]
    P1 --> B["Embedding config reflects OpenAI runtime"]
    P1 --> C["Trigger failure cannot leave zombie uploaded docs"]
    Req --> P2["P2 Verification + Cleanup"]
    P2 --> D["Delete removes chunks + processed artifacts"]
    P2 --> E["Upload-to-search canary"]
    P2 --> F["Gate check path/test"]
    P2 --> G["DLQ/stuck processing visibility"]
    Req --> Later["Deferred Until Measured Need"]
    Later --> H["Presigned upload"]
    Later --> I["Reindex trigger"]
    Later --> J["Status lifecycle redesign"]
```

## 5. P1 Design: Trust Fixes

P1 is the minimum implementation slice that makes the happy-path user promise honest. It was implemented on 2026-05-06; the subsections below remain the design record and acceptance contract for the completed P1 work.

### 5.1 P1-A: MongoDB Primary Vector Write Must Gate `completed`

Requirement coverage:

| Requirement | Status After This Design |
|-------------|--------------------------|
| DP-R7 | Closed for default-mode documents |

Pre-P1 behavior:

- `DocumentProcessor._write_to_chunk_indexes()` loops through every chunk index.
- Exceptions from every store are logged and swallowed.
- MongoDB can fail while the document still becomes `completed`.

Design:

- Treat the first configured chunk index as the authoritative primary store.
- Keep `factories/chunk_indexes.py` ordering as MongoDB first, S3 Vectors second.
- If the primary store fails in default processing mode, raise and let `process()` mark the document `failed`.
- If a secondary store fails, log and continue.
- Do not detect primary store by class name.
- Do not introduce a chunk-index registry until there is more than one authoritative retrieval store.

Implementation touchpoints:

| File | Change |
|------|--------|
| `om-insights-file-processing/file_processor/processing/document_processor.py` | Keep `_write_to_chunk_indexes()` index `0` fatal and later indexes non-fatal |
| `om-insights-file-processing/file_processor/factories/chunk_indexes.py` | Keep MongoDB first; list order defines primary/secondary role |
| `om-insights-file-processing/file_processor/tests/` | Add focused pipeline tests |

Implementation shape:

```python
for position, store in enumerate(self.chunk_indexes):
    try:
        store.store_vectors(vectors, index_name)
    except Exception:
        if position == 0:
            raise
        logger.error(...)
```

Acceptance criteria:

| Case | Expected Result |
|------|-----------------|
| No chunk indexes are configured | Pipeline logs that no chunk indexes are configured and still completes if all other steps succeed |
| MongoDB store succeeds, S3 Vectors disabled/stubbed | Document completes |
| MongoDB store raises | Document becomes `failed`; `processing_error` is set |
| MongoDB store succeeds, secondary store raises | Document completes; secondary failure is logged |
| `knowledge_base` mode | Still completes with zero chunks because chunk indexes are intentionally skipped |

What not to do:

- Do not add a new `indexed` status in P1.
- Do not make S3 Vectors fatal.
- Do not migrate retrieval to S3 Vectors.

### 5.2 P1-B: Embedding Config Must Reflect Runtime Truth

Requirement coverage:

| Requirement | Status After This Design |
|-------------|--------------------------|
| DP-R9 | Guarded for FP and MCP startup config; provider/model changes still require coordinated reindex planning |
| DP-R20 | Protected by explicit reindex rule |

Historical pre-P1 behavior:

- FP prod CDK set `EMBEDDING_PROVIDER=openai` at the time of this design. The later prod-entry PoA decision moved CDK/SSM to Bedrock-first before real production data.
- `document_worker_config.yaml` still presents Bedrock/Titan defaults.
- `OpenAIEmbedder` defaults to `text-embedding-3-small`.
- MCP defaults to OpenAI `text-embedding-3-small`.

Design:

- Add an explicit `embedding` block to `document_worker_config.yaml`.
- Make the current default provider/model OpenAI `text-embedding-3-small`.
- Keep the existing `bedrock` block for Bedrock-specific settings when provider is Bedrock.
- Keep `factories/embedder.py` reading provider/model from config/env consistently.
- Pass the configured OpenAI model into `OpenAIEmbedder`.
- Keep the high-level rule: any embedding provider/model change is cross-service and requires a reindex plan.

Suggested config shape:

```yaml
embedding:
  provider: ${EMBEDDING_PROVIDER:openai}
  model: ${OPENAI_EMBEDDING_MODEL:text-embedding-3-small}
  dimensions: ${EMBEDDING_DIMENSIONS:1536}
```

Implementation touchpoints:

| File | Change |
|------|--------|
| `om-insights-file-processing/file_processor/config/processing_lambdas_config/document_worker_config.yaml` | Add `embedding` block and clarify Bedrock is provider-specific |
| `om-insights-file-processing/file_processor/factories/embedder.py` | Read `embedding.provider` and `embedding.model`; pass OpenAI model to `OpenAIEmbedder` |
| `om-insights-file-processing/file_processor/adapters/embeddings/openai.py` | Keep model injectable; update comments to no longer say prod uses Bedrock by default |
| `om-insights-mcp-servers/mcp_server/executor/embeddings.py` | Runtime startup guard validates required provider/model/dimensions when configured |

Acceptance criteria:

| Case | Expected Result |
|------|-----------------|
| No env override in current prod-like config | FP chooses OpenAI `text-embedding-3-small` |
| `EMBEDDING_PROVIDER=bedrock` | FP chooses Bedrock adapter and uses Bedrock config |
| `OPENAI_EMBEDDING_MODEL` override | FP OpenAI embedder uses the override |
| MCP remains default | MCP query embeddings still match FP default |

What not to do:

- Do not change the embedding model without reindexing existing chunks.
- Do not remove Bedrock support.
- Do not make MCP silently query with a different model.

### 5.3 P1-C: Post-Upload Trigger Failure Must Not Create Zombie Documents

Requirement coverage:

| Requirement | Status After This Design |
|-------------|--------------------------|
| DP-R18 | Closed for trigger failure |

Pre-P1 behavior:

- `api/v1/user/documents/document_routes.py` uploads raw bytes and creates metadata.
- It then calls `trigger_document_processing()`.
- If trigger fails, the route returns `UPLOAD_FAILED`, but raw file and `documents` metadata can already exist.

Design:

- Split upload route error handling into explicit phases.
- If storage/metadata creation fails, return upload failure as today.
- If processing trigger fails after metadata exists, perform best-effort cleanup of the just-created document.
- If usage recording fails after trigger success, do not report upload failure to the user; log the usage failure for follow-up.
- Keep the user-facing API shape stable.

Preferred implementation flow:

```text
validate request
create raw file + document metadata
try trigger FP
  on trigger failure:
    best-effort delete just-created document
    return 500 PROCESSING_TRIGGER_FAILED
try record usage
  on usage failure:
    log error, keep upload success
return success
```

Implementation touchpoints:

| File | Change |
|------|--------|
| `om-insights-business-service/api/v1/user/documents/document_routes.py` | Split the broad `try/except` around upload, trigger, and usage recording |
| `om-insights-business-service/services/document_service.py` | Reuse `delete_document()` for trigger-failure cleanup |
| `om-insights-business-service/tests/` | Add route/service tests for trigger failure and usage-record failure behavior |

Acceptance criteria:

| Case | Expected Result |
|------|-----------------|
| Storage/metadata upload fails | Returns upload failure; no trigger attempted |
| Trigger send fails after metadata insert | Best-effort cleanup runs; response is `PROCESSING_TRIGGER_FAILED` or equivalent 500 |
| Cleanup after trigger failure fails | Error is logged; no silent success |
| Usage recording fails after trigger succeeds | Upload still succeeds; usage failure is logged |
| Local FP service down | Existing local behavior may continue logging, unless local trigger path is changed separately |

What not to do:

- Do not make UI call FP directly to avoid trigger complexity.
- Do not introduce a new upload orchestration service.
- Do not add presigned upload in this P1 slice.

### 5.4 P1-D: Queue Dedup, Parser Timeout, and Embedding Shape Guardrails

Requirement coverage:

| Requirement | Status After This Design |
|-------------|--------------------------|
| DP-R7 | Strengthened — invalid empty/mismatched vectors fail before storage |
| DP-R9 | Strengthened in FP and MCP prod startup guardrails |
| DP-R24 | Closed — same filename/size re-uploads process independently |

Design:

- Business Service processing dedup identity is `{document_id}:{action}`, not business+filename+size.
- LlamaParse and OpenAI embedding explicit timeouts are below Worker Lambda timeout so FP can fail/update status instead of letting Lambda die mid-call.
- Embedding provider output must have exactly one non-empty vector per chunk and consistent vector dimensions before any chunk-index write.
- Active prod CDK pins FP and MCP required embedding provider/model/dimensions from shared SSM values, and FP pins `PARSER_PROVIDER=basic_text` with `ALLOWED_PARSER_PROVIDERS=basic_text`; future Bedrock launch must change FP, MCP, vector index, and reindex plan together.

Implementation touchpoints:

| File | Change |
|------|--------|
| `om-insights-business-service/services/document_processing_trigger.py` | Use document/action dedup identity |
| `om-insights-file-processing/file_processor/processing/document_processor.py` | Validate embedding output before chunk-index write |
| `om-insights-file-processing/file_processor/adapters/parsers/llamaparse.py` | Pass SDK timeout fields |
| `om-insights-file-processing/file_processor/adapters/embeddings/openai.py` | Pass explicit OpenAI client timeout |
| `om-insights-file-processing/infra/stacks/file_processing_stack.py` | Wire prod provider/parser guardrails |

What not to do:

- Do not use filename/size for processing dedup; same visible file can be uploaded twice intentionally.
- Do not change the prod embedding provider without MCP alignment and a fresh-corpus or reindex plan.
- Do not make S3 Vectors fatal while MongoDB remains the authoritative retrieval store.

## 6. P2 Design: Verification, Delete Safety, and Operational Visibility

P2 makes the feature easier to trust, test, and operate.

### 6.1 P2-A: Delete Must Remove Retrievable Chunks and Processed Artifacts

Requirement coverage:

| Requirement | Status After This Design |
|-------------|--------------------------|
| DP-R10 | Closed for single document delete |
| DP-R11 | Closed if project delete uses document cleanup path |

Pre-P2 behavior:

- `DocumentService.delete_document()` deletes raw storage and metadata only.
- It does not delete `document_chunks`.
- It does not delete `processed/{business_id}/{document_id}/`.
- `ProjectService.delete_project()` calls `DocumentRepository.delete_by_project()`, which deletes document records only.

Current implementation:

- `DocumentService.delete_document()` is now the canonical single-document cleanup path.
- It best-effort deletes raw files, processed artifacts, retrievable chunks, metadata, and CE cache.
- `ProjectService.delete_project()` routes project documents through `DocumentService.delete_document()` when available.

Design:

- Make `DocumentService.delete_document()` the canonical single-document cleanup path.
- Add repository methods to delete chunks by `document_id` and `business_id`.
- Add storage-prefix deletion for processed artifacts.
- For project delete, fetch project documents and call the canonical document cleanup path per document.
- Preserve tenant scoping in every deletion query.

Implementation touchpoints:

| File | Change |
|------|--------|
| `om-insights-business-service/repositories/document_repository.py` | Add `find_by_project()`, `delete_chunks()`, and optionally `update_fields()` |
| `om-insights-business-service/services/document_service.py` | Delete chunks, raw object, processed prefix, then metadata; add storage prefix helper |
| `om-insights-business-service/services/project_service.py` | Use canonical document cleanup for project documents instead of metadata-only bulk delete |
| `om-insights-business-service/container.py` | Inject `DocumentService` into `ProjectService` or add a small cleanup collaborator |
| `om-insights-business-service/tests/test_document_service.py` | Add delete cleanup tests |

Recommended deletion order:

1. Verify document ownership.
2. Delete retrievable chunks from `document_chunks`.
3. Delete raw storage object.
4. Delete processed storage prefix.
5. Delete `documents` metadata.
6. Invalidate CE cache.

Rationale:

- Chunks are the most user-visible privacy risk because MCP can retrieve them.
- Raw/processed storage cleanup matters for privacy and cost.
- Metadata deletion should happen after best-effort artifact cleanup so failed cleanup can still be investigated.

Cleanup failure behavior:

- Cleanup should be best-effort and should not hang the user request indefinitely.
- If chunk deletion fails, log a high-signal cleanup failure with `business_id` and `document_id`, continue the remaining cleanup steps, and invalidate CE cache.
- A chunk deletion failure must be visible through an orphan-chunk audit query/runbook because chunks are the privacy-sensitive artifact.
- Metadata deletion should still remain last so the service has the best chance to clean retrievable artifacts before removing the visible document record.

Acceptance criteria:

| Case | Expected Result |
|------|-----------------|
| Delete one completed document | Metadata, chunks, raw object, processed artifacts removed |
| Delete one uploaded/unprocessed document | Metadata and raw object removed; chunk delete is harmless |
| Delete project with documents | Each document receives the same cleanup as single delete |
| Chunk cleanup raises | Error is logged with tenant/document context; delete continues best-effort; orphan audit can find leftovers |
| Delete missing document | Still returns not found |
| Delete default project | Still rejected |

What not to do:

- Do not leave project delete as metadata-only.
- Do not delete chunks without `business_id` scope.
- Do not introduce a separate user-facing delete flow.

### 6.2 P2-B: Upload-to-Search Canary

Requirement coverage:

| Requirement | Status After This Design |
|-------------|--------------------------|
| DP-R7 | Verified continuously |
| DP-R9 | Partially verified through retrieval |
| DP-R12 | Verified |
| DP-R13 | Verified |

Design:

- Add a small canary fixture document with unique text.
- Upload it through the same BS API used by the UI.
- Wait for `documents.status=completed`.
- Query through the normal BS query path with `document_id` scope.
- Assert `document_search` returns at least one chunk/source from the uploaded document.

Implementation options:

| Option | Use When |
|--------|----------|
| Local script | First version; fastest feedback for engineers |
| CI integration test | Once local script is stable |
| Scheduled production canary | Before or during beta |

Acceptance criteria:

- The canary uses public/internal APIs rather than writing directly to MongoDB.
- Failure tells the operator which step failed: upload, trigger, status, chunks, query, retrieval.
- It does not require a real customer business.

### 6.3 P2-C: Local Gate Confidence

Requirement coverage:

| Requirement | Status After This Design |
|-------------|--------------------------|
| DP-R6 | Closed |

Current behavior:

- Local FP `app.py` calls `WorkerService.process_record()` directly.
- The prod Router/Gate path is not exercised locally.

Design:

- Keep current `/process` route for fast local worker iteration.
- Add a local-only gate check path or test harness.
- Do not run a full local SQS emulator unless a real issue demands it.

Preferred implementation:

| Path | Behavior |
|------|----------|
| `POST /process` | Current worker-direct path |
| `POST /gate-check` | Runs `DocumentGate` validation and returns decision without forwarding |

Acceptance criteria:

- A developer can validate duplicate/file-size/storage/rate behavior locally.
- The local route does not exist or is disabled in production deployment.
- Pydantic message validation remains shared.

### 6.4 P2-D: DLQ and Stuck-Processing Visibility

Requirement coverage:

| Requirement | Status After This Design |
|-------------|--------------------------|
| DP-R15 | Closed when alarms/dashboard exist |
| DP-R19 | Partially closed with detection; full recovery can be later |

Current behavior:

- Input and worker DLQs exist in shared infra.
- Input/worker DLQ alarms and an initial dashboard graph are now implemented in shared observability.
- Richer FP Lambda error/duration/throttle panels are still pending.
- Worker timeout can leave documents in `processing`.

Design:

- Add CloudWatch alarms for input DLQ and worker DLQ depth.
- Add FP dashboard panels for processed/failed counts, Lambda errors, duration, throttles, and DLQ depth.
- Add an operator runbook query for stale `processing` documents.
- Defer automated requeue/watchdog until stuck processing is observed or beta requires it.

Acceptance criteria:

| Case | Expected Result |
|------|-----------------|
| Message reaches input DLQ | Alarm fires |
| Message reaches worker DLQ | Alarm fires |
| Worker timeout increases Lambda errors/duration | Dashboard makes it visible |
| Document stuck in `processing` | Operator can identify age and correlate with DLQ/logs |

What not to do:

- Do not build a new recovery service before alerts and runbooks exist.
- Do not mark stuck docs automatically failed without defining retry/requeue policy.

## 7. Future-Gated Designs

These are recognized design needs, but not part of P1/P2 unless product or scale evidence changes.

| Future Item | Trigger to Build | Design Direction |
|-------------|------------------|------------------|
| Presigned upload | Beta/legal users need files over 10MB | BS authorizes upload, UI uploads bytes to S3, BS still owns metadata and FP trigger |
| Reindex trigger | Embedding provider/model changes or S3 Vectors migration starts | Admin/EventBridge trigger to existing Reindex Lambda; require model/version selection |
| Rich status lifecycle | Users need partial success UX such as parsed-but-not-searchable | Add statuses like `parsed`, `indexed`, `index_failed` with UI/BS/FP/MCP coordination |
| S3 Vectors primary | Retrieval cost/scale demands migration | Promote S3 Vectors to authoritative store only after MCP reads it and canary proves parity |
| Worker queue sharding | Same-business bulk uploads become bottleneck | Partition FIFO group by measured key such as `business_id/project_id` |
| Vertical parser/chunker wiring | Second vertical requires different parsing/chunking behavior | Read vertical config at runtime; avoid `if vertical == "legal"` branches |
| `.doc` support truth | Closed for current prod path | UI/BS reject `.doc`; re-enable only with a capable secure parser and tests |
| In-flight delete defense | Closed for current Worker path | Worker checks document ownership/existence before writing chunks/reference/status and rolls back vectors/reference files if deletion is detected after writes |
| S3 versioned-delete semantics | Code closed for user delete; infra policy remains | BS user delete purges current/noncurrent object versions; lifecycle/audit/KMS policy is still a prod infra decision |
| `chunks.jsonl` DR artifact | Closed for default processing mode | FP writes chunk text/provenance/vectors to processed storage and delete cleanup removes the processed prefix |
| Images/PPTX/XLSX support | Beta evidence shows users need those formats | Add scan/quarantine and parser support first; images likely come before PPTX/XLSX |
| Contextual retrieval v2 | Retrieval eval shows context misses | Add generated context for embedding only; return original source text for legal citations |

### 7.1 Current Stop Rule

Do not implement the remaining future-gated items during normal product work unless their trigger is true. The current lean decision is:

```text
Plan carefully before first real data; do not build future sophistication before evidence.
```

This prevents both expensive rework and pre-beta over-engineering.

## 8. Data and Contract Changes

### 8.1 No New Public API Required For P1

P1 should not require UI API changes.

| Contract | Change |
|----------|--------|
| Upload endpoint | Same route; clearer failure handling |
| Document status | Same values: `uploaded`, `processing`, `completed`, `failed` |
| FP message | No change |
| MCP search | No change |

### 8.2 Internal Repository Changes

Suggested internal additions:

| Repository | Method | Purpose |
|------------|--------|---------|
| `DocumentRepository` | `update_fields(document_id, business_id, fields)` | Mark trigger failure or future status updates from BS |
| `DocumentRepository` | `delete_chunks(document_id, business_id)` | Delete retrievable chunks |
| `DocumentRepository` | `find_by_project(project_id, business_id)` | Let project delete clean each document |

These are internal implementation helpers, not new user-facing contracts.

## 9. Testing Plan

### 9.1 P1 Tests

| Test Area | Test |
|-----------|------|
| FP pipeline | Primary MongoDB chunk index failure returns `failed` and updates document status |
| FP pipeline | Secondary S3 Vectors failure does not fail document |
| FP pipeline | Knowledge-base mode still skips chunk indexes and completes with zero chunks |
| FP config | Default config selects OpenAI `text-embedding-3-small` |
| BS upload route | Trigger failure after upload cleans up or marks failure according to chosen implementation |
| BS upload route | Usage-recording failure after trigger success does not report upload failure |

### 9.2 P2 Tests

| Test Area | Test |
|-----------|------|
| BS delete | Single document delete removes chunks |
| BS delete | Single document delete removes processed prefix |
| BS project delete | Project delete applies document cleanup to all project documents |
| Local FP | Gate-check path exercises duplicate/file-size behavior |
| E2E canary | Upload fixture, wait for completion, query scoped doc, assert source/chunk returned |
| Infra | DLQ alarms synth/deploy with correct queue dimensions |

## 10. Rollout Order

| Order | Work | Why First/Next |
|-------|------|----------------|
| 1 | FP primary vector write fatal | Fixes the most dangerous silent correctness gap |
| 2 | Worker embedding config truth | Prevents future embedding drift while touching FP |
| 3 | BS trigger failure cleanup | Prevents upload failure zombies |
| 4 | Delete chunk/artifact cleanup | Prevents privacy/trust failure |
| 5 | Canary and local gate check | Makes correctness repeatable |
| 6 | DLQ alarms/dashboard | Makes production issues visible |
| 7 | Product decision: files over 10MB | Determines presigned upload timing |

This order keeps implementation lean:

- First make states truthful.
- Then make cleanup trustworthy.
- Then make the system observable.
- Then expand scale paths only when product evidence requires them.

Implementation sequencing note:

- Implement and verify Order 1 and 2 before Order 3.
- Order 1 and 2 are contained in File Processing and have lower blast radius.
- Order 3 touches the BS upload route, trigger behavior, cleanup, and usage recording, so it should be handled as its own focused change.

## 11. Implementation Checklist

### P1 Checklist

- [x] Update FP chunk-index write handling.
- [x] Add/adjust FP pipeline tests for primary vs secondary chunk-index failures.
- [x] Add explicit `embedding` config block.
- [x] Wire OpenAI model selection from config/env.
- [x] Update stale embedder/container comments that claim prod defaults to Bedrock.
- [x] Make Bedrock startup validation conditional on `EMBEDDING_PROVIDER=bedrock`.
- [x] Close neutral vertical fallback debt in the production gate.
- [x] Split BS upload route error handling by phase.
- [x] Add trigger-failure cleanup behavior.
- [x] Add BS tests for trigger and usage failure behavior.
- [x] Update requirements doc status for DP-R7, DP-R18, and DP-R21 if implementation closes them.

### P2 Checklist

- [x] Add chunk deletion repository method.
- [x] Add processed-prefix deletion helper.
- [x] Make `DocumentService.delete_document()` remove chunks/raw/processed/metadata/cache.
- [x] Make project delete use canonical document cleanup.
- [ ] Add orphan-chunk audit query/runbook for cleanup failures.
- [x] Add upload-to-search canary script.
- [x] Add local gate-check endpoint or equivalent test harness.
- [x] Add FP DLQ alarms and initial dashboard panel.
- [ ] Add stuck-processing recovery script or scheduled operator query.

## 12. Open Questions

| Question | Needed Before |
|----------|---------------|
| Should post-trigger failure cleanup delete metadata or mark document `failed`? | Answered in P1: best-effort delete the just-created document |
| Should usage-record failure after trigger success be user-visible? | Answered in P1: no, log and return upload success |
| Will beta legal users upload files over 10MB? | Presigned upload design |
| Is same-business sequential processing acceptable for beta bulk uploads? | Queue sharding decision |
| What admin surface should trigger reindex? | Embedding model/provider migration |

Recommended default answers for MVP:

- Cleanup metadata/raw on trigger failure if no SQS message was sent.
- Do not fail the user request for usage-record failure after trigger success; log and alert.
- Defer presigned upload until beta file-size evidence says it is needed.
- Keep `MessageGroupId=business_id` until bulk-upload bottlenecks are measured.
- Defer reindex trigger until an embedding/provider migration is planned.

## 13. Changelog

| Date | What | Why |
|------|------|-----|
| 2026-05-06 | Created Document Processing MVP hardening design | Converts approved requirements into implementation-ready P1/P2 design while preserving lean scalable boundaries |
| 2026-05-06 | Added execution-order, cleanup-failure, and empty-chunk-index refinements | Captures principal-engineer review notes before implementation starts |
| 2026-05-06 | Marked P1 implementation complete | Keeps the design doc aligned with implemented trust fixes and leaves P2/future work clearly pending |
| 2026-05-06 | Added P1 post-review corrections | Worker validation is provider-aware and gate fallback is neutralized after implementation review |
| 2026-05-06 | Marked implemented P2 confidence/safety items | Delete cleanup, local gate dry-run, initial DLQ alarms/dashboard, provider metadata, and vector-index parameterization are now implemented; canary, stuck-processing recovery, and orphan audit remain |
| 2026-05-07 | Added P1-D post-review hardening slice | Captures document-action dedup, invalid embedding validation, parser/embedding timeouts, and active prod provider/parser guardrail wiring |
| 2026-05-12 | Added future-gated prod-entry and quality items | Records `.doc`, in-flight delete, S3 versioned-delete, `chunks.jsonl`, format expansion, and contextual retrieval v2 as gated work, not current implementation scope |
| 2026-05-12 | Recorded implementation of code-level prod-readiness gates | `.doc` rejection, in-flight delete defense, S3 version purge, default-mode `chunks.jsonl`, FP/MCP embedding guardrails, parser allowlist, and local canary script are now implemented; scheduled ops and external infra remain |
| 2026-05-21 | Updated implementation touchpoints after FP service-split refactor | Active runtime paths now use `contracts/`, `adapters/`, `repositories/`, factories, and `processing/document_processor.py` |
