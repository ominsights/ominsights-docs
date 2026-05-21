# Document Processing Provider Alignment

| Field | Value |
|-------|-------|
| Status | Alignment plus implemented guardrail record |
| Last verified | 2026-05-12 |
| Audience | Product, engineering, AI agents, future maintainers |
| Feature owner | Cross-service: Business Service, File Processing, MCP, Context Engine, Infra |
| Related requirements | `ominsights-docs/document-processing/DOCUMENT_PROCESSING_END_TO_END_REQUIREMENTS.md` |
| Related design | `ominsights-docs/document-processing/DOCUMENT_PROCESSING_MVP_HARDENING_DESIGN.md` |
| FP current state | `ominsights-docs/document-processing/FILE_PROCESSING_CURRENT_STATE.md` |

## 1. Purpose

This document captures the agreed provider strategy for Document Processing.

The goal is to avoid the expensive mistake of indexing real production legal documents with one embedding model and later migrating them to another model.

The alignment is:

> Local may optimize for fast feature iteration with test data. Production must optimize for legal data control, provider-contract clarity, and embedding-model consistency.

This is not a code implementation plan. It is the decision frame that should guide the next design and implementation passes.

## 2. Core Decisions

| Decision | Alignment | Why |
|----------|-----------|-----|
| Local can use OpenAI embeddings | Yes | Local is for feature building and test/demo documents |
| Production should use Bedrock embeddings from the first real client document | Yes | Avoids future mass reindex from OpenAI vectors to Bedrock vectors |
| Local and production databases must be separated | Required | OpenAI vectors and Bedrock vectors must not be mixed in one retrieval corpus |
| Production parser should not default to LlamaParse for real legal data | Required direction | Real client legal documents should not leave the approved production data boundary by default |
| LlamaParse can remain local/dev tooling | Yes | Useful for speed and quality when using test/demo data only |
| Parser can change later without mandatory correctness reindex | Mostly yes | Old chunks remain searchable, but old docs only benefit from a new parser if deliberately reprocessed |
| Embedding provider/model changes require reindex | Always | Query vectors and stored vectors must live in the same embedding space |
| Saved `extracted.md` is the main processing-cost safety net | Yes | It avoids re-parsing when only chunking or embeddings need to change |
| Chunk/embedding backup is now a DR artifact, not retrieval | Yes | `chunks.jsonl` is written for same-contract Mongo restore and must not become a second retrieval source |
| Production MongoDB should start fresh on M10+ | Yes | Avoids migrating demo OpenAI vectors into the Bedrock production corpus |
| Production vector index dimensions must match the production embedding model | Required | Bedrock 1024d and OpenAI 1536d cannot share one vector index |
| MCP beta search should use the current runtime strategy | Required | Current MCP uses `$vectorSearch`, Mongo `$text`, regex fallback, and overview; it does not use Atlas `$search` today |
| Production MongoDB network access should be private | Required before real data | VPC peering first is the lean path; PrivateLink can come later if needed |

## 3. Environment Strategy

| Environment | Parser | Embeddings | Database | Data Rule |
|-------------|--------|------------|----------|-----------|
| Local feature building | LlamaParse or BasicText | OpenAI `text-embedding-3-small` | Local/dev database only; M0/Flex is acceptable | Test/demo documents only |
| Pre-prod smoke testing | Production-like parser if available | Same as intended prod | Isolated pre-prod database | Synthetic or approved test documents |
| Production beta | AWS-native or self-hosted parser path | Bedrock Titan v2, or chosen AWS embedding model | Fresh M10+ production database | Real client documents allowed only after provider and index dimensions are locked |
| Production long term | AWS-native/self-hosted parser with quality fallback path | Same prod embedding model unless a planned reindex event is approved | Dedicated production cluster; add Search Nodes when measured load requires | No silent model/provider drift |

Important:

- Local OpenAI plus prod Bedrock is acceptable only because local and prod corpora are isolated.
- It is not acceptable to index chunks with OpenAI and query them with Bedrock inside the same corpus.
- It is not acceptable for FP prod and MCP prod to use different embedding providers or models.
- It is not acceptable to migrate local/demo M0 data into the production Bedrock corpus. Prod starts fresh.

## 4. No-Reindex Rules

These rules exist because reindexing legal document corpora can become expensive, slow, and operationally risky.

| Rule | Meaning |
|------|---------|
| Pick prod embedding provider before real production data | Do not start prod with OpenAI if the intended long-term prod provider is Bedrock |
| Never change prod embedding provider/model casually | Treat it as a cross-service migration requiring explicit approval |
| FP and MCP embedding configs must match per environment | FP writes vectors; MCP creates query vectors |
| Store embedding metadata with chunks and processed metadata | Provider, model, and dimensions are MVP truth; contract version is P2+ |
| Keep prod database isolated from local/dev | Provider split is safe only across isolated corpora |
| Use `extracted.md` as reindex input when possible | Avoid LlamaParse/Textract/Docling re-parse cost if text extraction is still acceptable |
| Do not mix dimensions in one Atlas vector index | 1536d OpenAI and 1024d Bedrock vectors require separate indexes/corpora |
| Start production MongoDB empty | Do not migrate M0/local demo chunks into the production M10+ Bedrock corpus |
| Parameterize vector index creation | Never hardcode 1536d if production is Bedrock 1024d |

## 5. Current Code Reality

| Area | Current Runtime |
|------|-----------------|
| FP embedding default | Local/default worker config remains OpenAI `text-embedding-3-small` for test-data development |
| FP Bedrock support | Prod-entry CDK/SSM selects Bedrock through `EMBEDDING_PROVIDER=bedrock` before the first real corpus |
| MCP embedding default | Local/default MCP remains OpenAI `text-embedding-3-small` unless env overrides it |
| MCP Bedrock support | Prod-entry CE/MCP CDK reads the same Bedrock provider/model/dimensions SSM contract as FP |
| Stored chunk metadata | `embedding_provider`, `embedding_model`, and `embedding_dimensions` are stored today |
| Missing metadata | `embedding_contract_version` is not yet stored and is intentionally P2+ |
| FP parser selection | `PARSER_PROVIDER=auto` preserves current LlamaParse-if-credentials behavior; `llamaparse` and `basic_text` make it explicit |
| FP prod parser guardrail | Active FP CDK sets `PARSER_PROVIDER=basic_text` and `ALLOWED_PARSER_PROVIDERS=basic_text` so real legal data does not leave AWS by secret-presence accident |
| FP prod embedding guardrail | Active FP CDK sets required provider/model/dimensions to the Bedrock-first production corpus contract |
| MCP embedding guardrail | MCP validates required provider/model/dimensions at startup when required env vars are present; CE/MCP CDK reads the same FP embedding SSM params |
| Managed parser timeout | LlamaParse timeout is explicit at 240s, below the 300s Worker Lambda timeout |
| Embedding provider timeout | OpenAI embedding client timeout is explicit at 60s; future Bedrock adapter timeout should be verified during cutover |
| Missing parser config | Closed: explicit `PARSER_PROVIDER` exists |
| Parsed text backup | `processed/{business_id}/{document_id}/extracted.md` is written |
| Embedding backup | Default-mode `chunks.jsonl` includes chunk text/provenance and vectors for same-contract Mongo restore |
| MCP document search strategy | `$vectorSearch` first, Mongo `$text` second, regex lexical fallback third, overview fallback last |
| Atlas `$search` usage | Not used by current MCP `document_search` runtime |
| Vector index name | MCP expects `vector_index` |
| Current vector index script | `om-insights-mcp-servers/scripts/create_vector_index.py` is parameterized by provider/name/dimensions; local defaults may be OpenAI 1536d, but PoA production must run it with Bedrock 1024d |
| Standard chunk indexes | Business Service setup creates `business_id`, `document_id`, `(business_id, document_id, chunk_index)`, and text index on `content`, `document_filename`, `heading` |
| Current accepted formats | UI/BS accept PDF, DOCX, TXT |
| Current `.doc` truth gap | Closed by rejection; re-enable `.doc` only with a capable parser provider |
| Current chunk DR artifact | `chunks.jsonl` is written for default-mode processed documents; raw file, `extracted.md`, and `metadata.json` remain the other recovery layers |
| Current S3 retention truth | User delete purges raw and processed S3 object versions and fails closed if purge cannot be proven; FP rollback purges processed reference versions; lifecycle/audit/KMS retention remains a production bucket policy decision |

Evidence files:

| Concern | Files |
|---------|-------|
| FP embedder selection | `om-insights-file-processing/file_processor/lambdas/worker/container.py` |
| FP chunk metadata write | `om-insights-file-processing/file_processor/processing/document_processor.py`, `file_processor/repositories/mongo_chunk_index.py` |
| MCP query embedding | `om-insights-mcp-servers/mcp_server/executor/embeddings.py` |
| MCP search runtime | `om-insights-mcp-servers/mcp_server/executor/handlers/core/document_search.py` |
| Vector index script | `om-insights-mcp-servers/scripts/create_vector_index.py` |
| Standard/text indexes | `om-insights-business-service/scripts/setup_mongodb_indexes.py` |
| Parsed text backup | `om-insights-file-processing/file_processor/processing/reference_artifacts.py` |

## 6. MongoDB Atlas, Indexing, and Network Alignment

### 6.1 Cluster Tier Strategy

The production database strategy is intentionally separate from local/demo development.

| Stage | Cluster | Decision |
|-------|---------|----------|
| Local/dev | M0, Flex, or local deployment | Acceptable for test/demo data and local experiments |
| Production beta | Fresh M10+ dedicated cluster | Required before first real legal production document |
| Production scale | M10+ plus dedicated Search Nodes when measured load requires | Do not pre-buy complexity before load proves it |

Current MongoDB guidance nuance:

- Free/Flex clusters may be used for testing search/vector queries.
- Production vector/search workloads should use dedicated clusters; MongoDB recommends M10+ and separate Search Nodes for production search isolation.
- Free/Flex clusters do not provide the same production network, backup, metrics, or isolation posture as dedicated clusters.

Alignment:

> Do not migrate M0/demo chunks into production. Production starts empty on M10+ with the final production embedding model and vector index dimensions.

### 6.2 Search Runtime Strategy

Current MCP `document_search` does not use Atlas Search `$search`.

It uses this order:

1. `$vectorSearch` over `document_chunks.embedding`.
2. MongoDB `$text` over a normal text index.
3. Regex lexical fallback.
4. Overview fallback.

Therefore:

- Do not create beta plans that depend on Atlas `$search` unless MCP changes first.
- Keep the normal MongoDB text index for current lexical search.
- Add Atlas Search `$search` only after measured need and an MCP implementation change.

### 6.3 Required Indexes

Local/dev should keep the cheap standard indexes that make fallback search and scoped retrieval work.

| Index | Type | Purpose |
|-------|------|---------|
| `business_id` | Standard | Tenant-scoped filtering |
| `document_id` | Standard | Delete-before-insert, document lookup, cleanup |
| `(business_id, document_id, chunk_index)` | Compound standard | Ordered document-scoped retrieval |
| `(content, document_filename, heading)` | MongoDB text index | Current MCP `$text` search |

Production beta adds Atlas Vector Search:

| Field | Required Value |
|-------|----------------|
| Index name | `vector_index` unless MCP code is changed |
| Vector path | `embedding` |
| Dimensions | Match production embedding model; Bedrock Titan v2 alignment is 1024d unless a different Bedrock model is explicitly chosen |
| Similarity | Start with `cosine` unless model-specific guidance or measured retrieval quality says otherwise |
| Filter fields | `business_id`, `document_id`; add `vertical` only when MCP actually filters by vertical |

No-headache rule:

> Do not create a 1536d production vector index if production is intended to use Bedrock 1024d.

### 6.4 Vector Index Script Status

`om-insights-mcp-servers/scripts/create_vector_index.py` is now parameterized:

- index name: `vector_index`
- dimensions: `EMBEDDING_DIMENSIONS` / `MCP_EMBEDDING_DIMENSIONS`, falling back to OpenAI 1536d or Bedrock 1024d by provider
- filters: `business_id`, `document_id`, `embedding_provider`, `embedding_model`

For production Bedrock launch, run it explicitly with the locked production provider/model/dimensions:

```bash
EMBEDDING_PROVIDER=bedrock
EMBEDDING_MODEL_ID=amazon.titan-embed-text-v2:0
EMBEDDING_DIMENSIONS=1024
VECTOR_INDEX_NAME=vector_index
```

### 6.5 Network Strategy

| Stage | Network Path | Decision |
|-------|--------------|----------|
| Local/dev M0/Flex | Public endpoint plus narrow IP allowlist | Acceptable for demo/test data |
| Production beta M10+ | VPC peering first | Lean, private, sufficient for single-region AWS deployment |
| Later scale/compliance | PrivateLink if needed | Use when stricter endpoint-style access or multi-region topology justifies it |

Production must not rely on `0.0.0.0/0` allowlisting.

For M10+ with VPC peering:

- Atlas and AWS VPC CIDRs must not overlap.
- AWS private subnet route tables must route Atlas CIDR through the peering connection.
- Atlas network access still needs the appropriate VPC/CIDR access entry.
- Lambda security groups must allow outbound to Atlas.

### 6.6 Capacity Planning

Storage estimates based only on raw float dimensions are planning hints, not capacity truth.

Actual usage includes:

- BSON array overhead.
- Chunk text.
- Metadata fields.
- Standard indexes.
- Text index.
- Vector index.
- Fragmentation and replication overhead.

Decision:

- Use rough math only for early planning.
- Validate with sample production-shaped documents and Atlas collection/index stats before committing capacity claims.
- M10 is the beta floor because it unlocks dedicated-cluster posture and private network options, not because the first beta dataset necessarily needs all 10GB.

Reference docs:

| Topic | Link |
|-------|------|
| Atlas cluster comparison | https://www.mongodb.com/docs/atlas/manage-clusters/ |
| MongoDB Search deployment options | https://www.mongodb.com/docs/atlas/atlas-search/about/deployment-options/ |
| Vector Search index fields | https://www.mongodb.com/docs/vector-search/index/vector-search-type/ |
| Flex limitations including private endpoint/network peering limits | https://www.mongodb.com/docs/atlas/reference/flex-limitations/ |

## 7. Provider Boundary

### 7.1 Embeddings

Embeddings are retrieval infrastructure, not just model utility.

Changing embedding providers changes the vector space. OpenAI `text-embedding-3-small` vectors and Bedrock Titan vectors are not interchangeable. Even if both are high quality, the stored vectors and query vectors must come from the same model family and dimensionality.

Production recommendation:

| Phase | Provider |
|-------|----------|
| Before real prod data | Decide the prod embedding provider |
| First real prod document | Use the chosen prod provider |
| After prod data exists | Do not change without reindex plan |

### 7.2 Parsing

Parser changes are less dangerous than embedding changes.

A parser transforms raw bytes into text/Markdown. If the parser changes tomorrow, old chunks do not become mathematically invalid. They remain searchable because they were embedded with the same embedding model.

However, parser changes can still create a quality migration need:

| Change | Mandatory Reindex? | Optional Quality Migration? |
|--------|--------------------|-----------------------------|
| LlamaParse to BasicText for new docs | No | Only if old docs should be reprocessed |
| BasicText to Textract for scanned docs | No | Yes, if old scanned docs had poor extraction |
| Textract to Bedrock/Claude parser | No | Yes, if old docs need higher-quality structure |
| Embedding model/provider change | Yes | Not optional if retrieval must keep working |

Production parser direction:

- Do not default to LlamaParse for real legal client documents unless enterprise/security approval explicitly allows it.
- Prefer AWS-native or self-hosted parsing for production legal documents.
- Use LlamaParse locally for speed and quality with test/demo documents only.
- Keep parser swaps behind `ParserProtocol` and `PARSER_PROVIDER`; do not branch inside the pipeline by parser name or vertical.
- Benchmark heavy self-hosted parsers such as Docling before choosing Lambda versus ECS. Text-heavy conversion and OCR-heavy conversion have different memory/timeout economics.

### 7.3 Format Expansion

Current accepted formats are PDF, DOCX, and TXT. Legacy DOC, images, PPTX, XLSX, CSV, HTML, and RTF are not accepted today.

Lean expansion order:

| Stage | Decision |
|-------|----------|
| Pre-prod now | Do not broaden formats. `.doc` is rejected until a capable parser is selected. |
| Before accepting broader Office/image uploads in prod | Decide malware scanning/quarantine before parser execution. |
| Beta evidence | Add image/OCR support first if users upload scanned/stamped/photographed docs. |
| Later evidence | Add PPTX/XLSX/CSV only when real users hit those walls. |

Docling is a strong candidate for future multi-format parsing because its official docs list PDF, DOCX, PPTX, XLSX, HTML, images, and more as supported formats. Treat that as candidate capability, not runtime truth, until benchmarked in OmInsights containers. Reference: https://docling-project.github.io/docling/usage/supported_formats/

## 8. Legal Data Control

Legal documents may include privileged, confidential, or commercially sensitive material.

Provider posture must be reviewed before real production data flows through any external service.

Current reference points:

| Provider | Public Position To Verify Before Prod |
|----------|----------------------------------------|
| AWS Bedrock | AWS states Bedrock prompts/completions are not used to train AWS models or distributed to third parties. Reference: https://docs.aws.amazon.com/bedrock/latest/userguide/data-protection.html |
| OpenAI API | OpenAI states API inputs/outputs are not used for training by default. Reference: https://platform.openai.com/docs/models/how-we-use-your-data |
| LlamaCloud/LlamaParse | LlamaCloud is a hosted document processing service with enterprise/security positioning. Reference: https://docs.cloud.llamaindex.ai/ |
| AWS Textract | AWS documents encryption/data-protection controls for Textract workloads. Reference: https://docs.aws.amazon.com/textract/latest/dg/encryption.html |
| GuardDuty Malware Protection for S3 | AWS documents automatic scans for newly uploaded S3 objects and EventBridge scan-completion events. Reference: https://docs.aws.amazon.com/guardduty/latest/ug/s3-malware-protection-capability.html |

Alignment:

- OpenAI/LlamaParse are acceptable local/dev accelerators when only test/demo documents are used.
- Production legal data should prefer AWS-native or self-hosted processing unless a vendor contract/security review explicitly approves another path.
- "Not used for training" is not the same as "inside our production data boundary." For legal production defaults, the boundary matters.
- Before enabling broader Office/image uploads in production, decide where malware scanning/quarantine sits. The lean default is S3-level scan/quarantine before FP parses.
- For legal citations, `extracted.md` is the canonical parsed source after successful processing. Do not re-parse automatically and shift citations without an explicit reprocess event.

## 9. Startup and Runtime Guardrails Needed

These are not all implemented today. They are the guardrails needed before the provider split becomes production policy.

| Priority | Guardrail | Owner | Why |
|----------|-----------|-------|-----|
| Must-have before first real doc | Separate Mongo databases for local/dev/prod | Platform/Infra | Prevents OpenAI and Bedrock vectors from mixing |
| Must-have before first real doc | Fresh M10+ production cluster | Infra | Starts production with the final Bedrock corpus instead of migrated demo data |
| Must-have before first real doc | Parameterize `create_vector_index.py` by provider/dimensions | MCP/Infra | Done; use `EMBEDDING_PROVIDER`/`EMBEDDING_DIMENSIONS` for Bedrock production |
| Must-have before first real doc | Create production `vector_index` with production dimensions | MCP/Infra | Makes MCP `$vectorSearch` compatible with stored embeddings |
| Must-have before first real doc | Add explicit `PARSER_PROVIDER` | FP | Done; prod must set it deliberately before real legal data |
| Must-have before first real doc | FP prod and MCP prod embedding config validation | FP/MCP/Infra | Implemented through required provider/model/dimensions guardrails; keep SSM values aligned during cutover |
| Must-have before first real doc | Production embedding provider allowlist | FP/Infra | FP and MCP can fail fast through required provider/model/dimensions; set to Bedrock only during the fresh-corpus Bedrock cutover |
| Must-have before first real doc | VPC peering or equivalent private Atlas access | Infra | Keeps real legal data traffic off broad public allowlists |
| Must-have before first real doc | `.doc` acceptance truth resolved | BS/FP/UI | Implemented by rejecting `.doc`; re-enable only with capable parser support |
| Must-have before first real doc | In-flight delete write-time defense | BS/FP | Implemented with pre/post vector-write existence checks and rollback |
| Must-have before first real doc | S3 versioned-delete purge | Infra/BS/FP | Implemented for user delete; lifecycle/audit retention remains an infra policy decision |
| Should-have before beta | Store `embedding_provider` with every chunk | FP | Done; makes mixed corpus detection possible |
| Should-have before beta | Store `embedding_dimensions` with every chunk | FP | Done; prevents dimension/index confusion |
| Should-have before beta | Prod parser allowlist | FP/Infra | Fail closed for legal real-data mode |
| Should-have before beta | `chunks.jsonl` DR artifact | FP/Infra | Implemented for default mode; scheduled restore drill remains future ops work |
| Should-have before beta if broader formats are enabled | Malware scan/quarantine | Infra/BS/FP | Do not parse untrusted Office/image files before scan policy is decided |
| Nice-to-have P2+ | PrivateLink evaluation | Infra | Useful if stricter network posture or topology justifies endpoint-level access |
| Must-have before first real doc | MCP startup model/dimension guard | MCP | Implemented; prod must set required provider/model/dimensions from the same shared parameters as FP |
| Nice-to-have P2+ | Reindex runbook before any embedding migration | Platform/FP/MCP | Avoids mixed-model partial migration risk |
| Nice-to-have P2+ | Store `embedding_contract_version` | FP/MCP | Useful when multiple embedding generations exist; not needed for MVP if `embedding_model` and `embedding_provider` are enforced |

MVP note:

- `embedding_model` is already stored today and is enough to detect simple model mismatch for the first production contract.
- `embedding_provider` is now stored because model IDs alone can be ambiguous across providers.
- `embedding_contract_version` is deliberately P2+; it becomes valuable only when OmInsights intentionally supports multiple embedding generations or migration waves.

Fail-fast production rule:

> If real-production legal processing is configured for Bedrock, FP and MCP must fail startup when the environment resolves to any other embedding provider.

FP and MCP now support startup guards, and the active prod-entry CDK/SSM pins them to the Bedrock contract before first real data. If leadership reverses that first-real-data decision, FP, MCP, SSM, and Atlas `vector_index` dimensions must be changed together before any real document is uploaded.

## 10. Ready Status Alignment

User-facing `Ready` should mean:

> File Processing successfully wrote chunks to the authoritative primary retrieval store using the active embedding contract for that environment.

For MVP, `Ready` does not need to synchronously call MCP for every document.

Why:

- FP primary MongoDB write is the immediate document-level contract.
- MCP live retrieval is a cross-service canary concern.
- Calling MCP on every upload would add latency and coupling to the processing path.

Follow-up:

- Add a periodic upload-to-search canary later.
- Keep MCP required provider/model/dimension env vars aligned with FP before any Bedrock or model launch.

## 11. SQS and Bulk Upload Alignment

Same-business sequential processing is acceptable for MVP.

Current worker queue grouping by `business_id` is conservative and good for early legal workflows:

- It avoids one business overwhelming worker capacity.
- It keeps ordering and retry behavior simple.
- It favors correctness and tenant fairness over peak bulk throughput.

Do not shard the worker queue yet.

Future measured triggers:

| Signal | Possible Response |
|--------|-------------------|
| One business uploads 50+ docs and processing lag becomes user-visible | Consider grouping by `business_id + upload_batch_id` |
| Reindex jobs block normal uploads | Add separate reindex queue |
| Paid tiers need faster processing | Add priority queues or tier-based concurrency |

## 12. DLQ and Stuck Processing Alignment

Documents must not stay silently stuck in `processing`.

Desired behavior:

| Failure Point | Current Risk | Target Behavior |
|---------------|--------------|-----------------|
| Router/input message reaches DLQ | Document may remain `uploaded` | Alert and mark failed or queue for operator recovery |
| Worker message reaches DLQ | Document may remain `processing` | Alert and mark failed with `processing_dead_lettered` |
| Retryable vendor failure repeats | Message eventually DLQs | Preserve error, allow explicit retry/reprocess |

Lean implementation order:

1. Add DLQ alarms. Done for input/worker DLQs in shared observability.
2. Add stuck-processing query/runbook.
3. Add manual or scheduled reconciler.
4. Only later add a richer admin recovery UI if needed.

## 13. What Not To Do Yet

| Do Not | Reason |
|--------|--------|
| Do not build a full workflow service for document processing | The current async worker model is sufficient |
| Do not switch prod from OpenAI to Bedrock after real data exists without reindex plan | This creates the exact reindex headache we are avoiding |
| Do not make local use Bedrock just for symmetry | It adds AWS cost/credential friction without product value |
| Do not let local and prod share `document_chunks` | Provider split becomes unsafe |
| Do not treat LlamaParse as prod legal default just because quality is good | Legal data boundary matters |
| Do not treat `chunks.jsonl` as a retrieval store | It exists for same-contract disaster recovery, not query-time reads |
| Do not shard SQS before measuring bulk upload pain | Current FIFO grouping is acceptable for MVP |
| Do not rely only on after-the-fact chunk metadata to catch prod provider drift | Prod should fail before it writes the wrong vectors |
| Do not migrate M0/demo chunks into M10 production | Local/demo chunks are OpenAI-shaped and should not enter the Bedrock production corpus |
| Do not create Atlas `$search` indexes for beta unless MCP changes to use `$search` | Current MCP uses Mongo `$text`, not Atlas `$search` |
| Do not rename `vector_index` in Atlas without changing MCP | Current MCP expects `vector_index` |
| Do not regress `create_vector_index.py` back to hardcoded 1536 for Bedrock prod | It would create the wrong vector index dimensions |
| Do not use `0.0.0.0/0` for production Atlas network access | Real legal data requires tighter network control |
| Do not broaden formats before scan/quarantine decision | Office/image expansion changes the security surface |
| Do not treat lossy LLM distillation as legal source text | Context may help embeddings, but user-visible citations must return original text |
| Do not remove version-aware delete permissions/tests | A versioned bucket can retain noncurrent objects after ordinary deletes |

## 14. Review Questions Before Next Implementation Pass

| Question | Recommended Default |
|----------|---------------------|
| Are local and prod already using separate Mongo databases? | They must be separated before real prod docs |
| Will prod beta process real client legal documents? | If yes, choose Bedrock/prod parser path before launch |
| Which Bedrock embedding model/dimensions are the prod contract? | Pick once, write it into FP and MCP configs |
| Is production MongoDB a fresh M10+ cluster? | Yes before first real document |
| Has `create_vector_index.py` been parameterized away from hardcoded 1536d? | Done; verify env values before Bedrock prod |
| Does Atlas `vector_index` match the MCP code name and Bedrock dimensions? | Required before first real document |
| Are we using Mongo `$text` or Atlas `$search` in MCP? | Current runtime uses Mongo `$text`; do not assume `$search` |
| Is VPC peering ready for M10+ prod? | Recommended before beta real data |
| Should BasicText be enough for prod beta docs? | Only if beta docs are text-based PDFs/DOCX |
| What parser is acceptable for scanned legal PDFs? | Textract or Bedrock/document parser evaluation |
| Should LlamaParse be allowed in prod behind an explicit flag? | Default no for legal real-data mode |
| What is the first reindex trigger surface? | Manual runbook first, admin UI later |
| Should `.doc` remain accepted? | Current answer: no; rejected until a capable parser is selected |
| Should `chunks.jsonl` include embeddings or text/provenance only? | Current answer: include embeddings for same-contract Mongo restore |
| Where does malware scanning sit if images/Office formats expand? | S3 quarantine/scan before FP parse is the lean default |
| What does delete mean for versioned S3 artifacts? | Current user-delete path purges versions; lifecycle/audit retention remains a prod bucket policy |

## 15. Decision Summary

The best path for OmInsights is:

1. Keep local fast: OpenAI embeddings and LlamaParse are fine for test/demo data.
2. Keep prod clean: Bedrock embeddings from the first real production document.
3. Keep corpora isolated: no shared local/prod `document_chunks`.
4. Start production MongoDB fresh on M10+; do not migrate M0/demo vectors.
5. Create `vector_index` with production dimensions before first real document.
6. Keep MCP aligned with current runtime: `$vectorSearch`, Mongo `$text`, regex fallback, overview.
7. Use VPC peering first for production Atlas networking; evaluate PrivateLink later only if needed.
8. Keep parser flexible: parser swaps are allowed, but prod legal defaults should stay AWS-native or self-hosted.
9. Keep reindex rare: embedding model/provider changes require explicit cross-service migration planning.
10. Keep the MVP lean: fix guardrails before building heavy new infrastructure.

Before the first real production document, execute the deployment gates in [Document Processing PoA Production Readiness Runbook](./DOCUMENT_PROCESSING_POA_PROD_READINESS_RUNBOOK.md). This provider alignment doc decides the safe path; the runbook proves the selected provider/index/network/secrets contract is actually ready in AWS and Atlas.

## 16. Changelog

| Date | What | Why |
|------|------|-----|
| 2026-05-06 | Created provider alignment doc | Captures agreed local-vs-prod provider strategy, legal data boundary, no-reindex rules, and lean scalable guardrails before implementation |
| 2026-05-06 | Prioritized guardrails and added prod fail-fast rule | Makes the next implementation pass clear and prevents accidental OpenAI vectors in a Bedrock production corpus |
| 2026-05-06 | Added MongoDB Atlas, indexing, and network alignment | Captures the M10+ fresh-prod decision, `vector_index`/1024d Bedrock rule, current MCP `$vectorSearch` + Mongo `$text` runtime, VPC peering path, and no-M0-migration rule |
| 2026-05-06 | Recorded implemented provider-readiness guardrails | `PARSER_PROVIDER`, stored provider/dimensions, parameterized vector-index creation, and FP required-provider guard were implemented; MCP mismatch guard was added later on 2026-05-12 |
| 2026-05-07 | Recorded prod FP guardrail wiring and provider timeouts | FP CDK gained provider guardrails, secure basic-text prod parser selection, explicit LlamaParse timeout, and explicit OpenAI embedding timeout |
| 2026-05-12 | Aligned active PoA provider contract to Bedrock-first | Prod-entry FP/MCP CDK and shared SSM now pin Bedrock Titan 1024d before first real data; local/default OpenAI remains for test-data development |
| 2026-05-07 | Linked PoA production readiness runbook | Provider choice is not production-safe until Atlas index dimensions, FP/MCP config, networking, secrets, and smoke proof are verified together |
| 2026-05-12 | Added phased format/parser/DR alignment | Captures `.doc` truth gap, future Docling/AWS-native parser evaluation, malware scan decision point, in-flight delete defense, S3 versioned-delete semantics, and `chunks.jsonl` as a prod-entry DR artifact rather than pre-prod work. |
| 2026-05-12 | Recorded implementation of prod-entry guardrails | `.doc` rejection, in-flight delete defense, default-mode `chunks.jsonl`, S3 version purge, FP/MCP embedding guardrails, parser allowlist, and prod alarm subscriber enforcement are now implementation truth; lifecycle policy, broad format support, scan/quarantine, and scheduled canaries remain deferred. |
| 2026-05-21 | Updated FP service-split evidence paths | Provider/corpus decisions are unchanged; evidence paths now point at `lambdas/worker/container.py`, adapter modules, processing collaborators, and repositories. |
