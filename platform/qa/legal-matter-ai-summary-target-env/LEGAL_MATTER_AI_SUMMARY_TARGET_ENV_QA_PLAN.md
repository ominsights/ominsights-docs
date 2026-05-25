# Legal Matter AI Summary Target Environment QA Plan

Status: active QA design and evidence log.
Target: local running stack first, deployed dev or stage second.
Run id: `legal-summary-target-qa-20260525-local`.
Last updated: 2026-05-25.

## Purpose

This gate proves the Legal matter AI summary and enrichment workflows through real service boundaries:

```text
Business Service -> Context Engine -> MCP Server -> provider/document evidence -> Mongo sinks
```

A healthy HTTP response is not enough. The release gate passes only when catalog truth, execution truth, source-ledger truth, summary persistence truth, and lawyer-facing output quality line up in Mongo.

## Target Baseline

Local services:

```text
Business Service: http://localhost:8005
Context Engine:  http://localhost:8000
MCP Server:      http://localhost:8001
File Processing: http://localhost:8002
```

Target Mongo databases:

```text
business-service
context-engine
mcp-server
```

Current repo heads captured at baseline:

```text
om-insights-business-service: 5cf2ae6
om-insights-context-engine:   8ece388c
om-insights-mcp-servers:      2690889
ominsights-docs:              a8cf89f
```

Environment presence only, never secret values:

```text
MONGODB_URI: present
OPENAI_API_KEY: present
CE_API_KEY: present
JWT_SECRET: present
MCP_INDIAN_KANOON_API_TOKEN: present
LEGAL_ECOURTS_INDIA_API_TOKEN: present
LEGAL_MATTER_AI_SUMMARY_LOCAL_WORKER_ENABLED: present
LEGAL_MATTER_AI_SUMMARY_QUEUE_URL: absent for local
```

Local worker mode is expected for this target. Deployed dev or stage must repeat the same gate with SQS/event-source validation.

## QA-Owned Data Policy

Use real providers and real services. Runtime QA must not mock CE, MCP, Indian Kanoon, eCourts, Mongo, Redis, or document search.

Allowed:

```text
seed mcp-server.tools
create QA users/businesses/matters
import the selected real CNRs
upload or link QA documents when needed
delete QA-owned data by run_id, matter_id, document_id, or business_id
restart local MCP after seeding to clear catalog cache
```

Not allowed:

```text
drop broad collections
delete unrelated user data
write final summaries directly into Mongo
patch production code only to pass a QA case
print secrets or provider tokens
```

## Required MCP Catalog Truth

Seed validation must pass before seeding:

```bash
cd /Users/yaswanthmuppala/Om_Projects/om-insights-mcp-servers
python3 -m scripts.seed_tools --validate-only
```

Seed must target `mcp-server.tools`, not `business-service.tools`:

```bash
MCP_MONGODB_DATABASE=mcp-server python3 -m scripts.seed_tools
```

Required tool slugs:

```text
document_search
legal_research_query_builder
legal_authority_search
precedent_research
legal_case_summary_generation
legal_case_summary_enrichment
```

Catalog checks:

```text
legal_research_query_builder provides legal_research_query
legal_authority_search requires legal_research_query and provides authority_results
precedent_research requires legal_research_query and authority_results and provides research_results
legal_case_summary_generation requires research_results and provides matter_ai_summary
legal_case_summary_enrichment provides matter_ai_summary_patch
legal_case_summary_enrichment uses upsert, resolve, add_ref, remove_ref only
legal_case_summary_enrichment does not expose append-only, v1, or compatibility fallback behavior
```

Because MCP Redis catalog cache is enabled, restart MCP or explicitly invalidate the cache after seeding before CE verification.

## Service Health Gate

Expected:

```text
Business Service /health: healthy
Context Engine /health: healthy, Mongo connected, Redis connected
MCP /health: healthy, Mongo connected, tool_catalog ready
File Processing /health: ok
```

If any service is running in reload mode, record it. Final deployed QA should use stable non-reload processes where possible.

## CE Catalog And Artifact Chain Gate

Call CE `/v1/context-engine/extract` directly with:

```json
{
  "query": "Generate a source-checkable Legal matter summary from the bounded matter brief and provider-backed authorities.",
  "response_mode": "raw_json",
  "active_tools": ["legal_case_summary_generation"],
  "metadata": {
    "operation": "legal_matter_summary_target_qa",
    "qa_run_id": "legal-summary-target-qa-20260525-local",
    "matter_brief": {},
    "execution_policy": {
      "skip_cache": true,
      "max_tool_calls": 5,
      "tool_stage_deadline_seconds": 75
    }
  }
}
```

Verify:

```text
CE discovers the transitive chain from MCP metadata
CE auto-inserts query builder, authority search, and precedent research
CE executes all phases without deadline skip
context_strategy.actual does not report a cache hit
structured_data.matter_ai_summary exists
mcp-server.tool_executions contains correlated executions for the chain
```

Hard fail:

```text
CE cannot see seeded tools
auto-materialization is incomplete
tool result artifacts are missing
cache is used despite skip_cache=true
```

## Indian Kanoon Provider Gate

Run provider-backed execution through MCP or CE. Do not use only a raw provider curl.

Verify normalized `authority_results`:

```text
provider is indian_kanoon
document_id is present
title is present when provider supplies it
court/date/citations are preserved when supplied
URL is source-checkable
headline, fragment, or hydrated excerpt is available when supplied
score/relevance fields are bounded and provider-neutral
warnings are structured
no token, password, or provider secret appears in response/logs/tool_executions
```

Lawyer-quality rule: if the provider returns zero or weak authorities, the summary must say so honestly. A confident-looking precedent summary with no usable authorities is a blocker.

## CNR Initial Summary Matrix

Run these real CNRs:

```text
APGU1E0006582015
APGU1E0008652025
APGU230001392018
APGU170003912025
APGU170000142019
```

For each CNR:

```text
POST /v1/businesses/me/verticals/legal/matters/import-cnr/preview
POST /v1/businesses/me/verticals/legal/matters/import-cnr/confirm
poll business-service.vertical_legal_matter_ai_summaries
GET /v1/businesses/me/verticals/legal/matters/{matter_id}/intelligence-brief/latest
GET /v1/businesses/me/verticals/legal/matters/{matter_id}/intelligence-brief/status
```

Verify sinks:

```text
business-service.vertical_legal_matter_ai_summaries
business-service.vertical_legal_matter_source_ledger
business-service.vertical_legal_intelligence_observations when enabled
mcp-server.tool_executions
context-engine.eval_events where configured for the request path
```

Lawyer review checks:

```text
summary explains the case, posture, next risk, and preparation value
case_overview and precedent_summary are source-grounded
current_status is deterministic Business Service state
thin CNRs stay cautious
no invented CPC order, relief type, statute, hearing result, party role, or deadline
source_refs are resolvable
manual verification is encouraged, never dismissed
```

## Document Chunk And Enrichment Matrix

First inspect existing `business-service.documents` and `business-service.document_chunks` for linked, usable QA documents. If no suitable document exists, upload a QA document through the real Business Service and File Processing path, then link it to the QA matter.

Trigger:

```text
POST /v1/businesses/me/verticals/legal/matters/{matter_id}/intelligence-brief/refresh
```

Verify:

```text
source ledger delta is detected
CE request uses only delta document_ids
document_search runs only when delta documents exist
MCP enrichment emits upsert, resolve, add_ref, or remove_ref
MCP never patches current_status
MCP never rewrites case_overview, precedent_summary, or research_results
BS marks resolved items as visible resolved state, not deleted
display caps mark below_display_cap but do not delete persisted items
base summary is superseded only after the enrichment summary is persisted
existing completed summary remains visible if enrichment fails
```

Hard fail:

```text
stable memory is rewritten
old visible risks disappear silently
source_refs are fabricated or unresolvable
MCP emits stale append-only contract
```

## eCourts Refresh And Source Ledger Signal Gate

For imported matters:

```text
POST /v1/businesses/me/verticals/legal/matters/{matter_id}/check-updates
```

Verify:

```text
latest court_snapshot is written to vertical_legal_matter_source_ledger
change signals stay in vertical_legal_change_signals
critical and high signals are included as source-ledger delta hints
summary status exposes refresh_mode, highest_signal_severity, court_signal_count, and new_delta_count
core fact delta selects court_refresh_required
new legal issue selects research_refresh_suggested
no automatic mutation happens without user-triggered refresh
```

## Failure, Idempotency, And Abuse Gate

Run:

```text
duplicate confirm for same CNR
bad CNR preview
no-delta intelligence-brief refresh
thin-data CNR summary
document chunk with prompt-injection text
enrichment with unrelated document evidence
retry of failed or pending summary input hash
```

Expected:

```text
duplicate imports are idempotent
bad provider data returns safe product error
summary failure never breaks matter import
no-delta refresh returns no_new_sources
prompt-injection text is treated as source text, not instructions
unrelated evidence creates warning or no patch, not invented legal state
skip_cache=true prevents response cache reuse
```

Provider-failure tests must run in an isolated local service process or controlled env override, not by corrupting shared `.env.local`.

## Five-Hour Soak

Loop through the imported QA matters for at least five hours:

```text
poll summary status
run latest summary read
run check-updates where safe
run refresh where deltas exist
sample Mongo sink rows
record latency and failure reasons
```

Success:

```text
no stuck pending summaries
no duplicate chain executions for one idempotency key
no cache-contaminated structured extraction
no unbounded tool execution fanout
no source ledger drift
no secret leakage
no schema-drift payload accepted into persistence
```

## Mongo Sink Evidence

The final QA report must include redacted evidence from:

```text
mcp-server.tools
mcp-server.tool_executions
context-engine.eval_events when emitted
business-service.vertical_legal_matter_ai_summaries
business-service.vertical_legal_matter_source_ledger
business-service.vertical_legal_change_signals
business-service.vertical_legal_intelligence_observations
business-service.documents
business-service.document_chunks
```

Every evidence row must be traceable by one of:

```text
qa_run_id
business_id
matter_id
summary_id
document_id
execution_id
request_id
created_at time window
```

## Readiness Scoring

Score only after all checkpoints finish:

```text
Production readiness
Scalability
Maintainability
AWS readiness
Lawyer usefulness
Grounding/source trust
```

Hard fail examples:

```text
wrong Mongo DB seeded
CE cannot discover MCP chain
summary stores unsupported legal claims
tool_executions absent for completed summary
source ledger missing for court or document deltas
enrichment rewrites stable sections
current summary disappears after failed enrichment
secrets appear in logs or Mongo
```

## Evidence Log

### CP0 Baseline

Initial inspection found:

```text
business-service.vertical_legal_matters: 5
business-service.vertical_legal_matter_ai_summaries: 14
business-service.vertical_legal_matter_source_ledger: 10
business-service.vertical_legal_change_signals: 0
business-service.vertical_legal_intelligence_observations: 4
business-service.documents: 16
business-service.document_chunks: 97
context-engine.eval_events: 813
mcp-server.tools: 10
mcp-server.tool_executions: 1096
```

All four local services reported healthy at baseline.

### CP1 MCP Catalog

Result: passed.

Evidence:

```text
Seed validation: 10 MCP tool seed definitions validated.
Target seed: mcp-server.tools, not business-service.tools.
Required active slugs present: document_search, legal_research_query_builder,
legal_authority_search, precedent_research, legal_case_summary_generation,
legal_case_summary_enrichment.
Enrichment catalog contract: live operations are upsert, resolve, add_ref, remove_ref.
No append-only/v1/fallback wording was found in the active enrichment seed.
```

### CP2 Indian Kanoon Provider

Result: passed.

Evidence:

```text
Execution path: MCP execute_tool, not raw provider curl.
Tool: legal_authority_search.
Result: 3 normalized provider-backed authorities.
Normalized fields present: provider, document_id, title, court/date where supplied,
URL, relevance/score, fragments/excerpts, provider metadata.
Secret hygiene: recent Legal tool_executions checked, secret leak count 0.
```

### CP3 Direct CE Chain

Result: passed after timeout-budget alignment.

Evidence:

```text
Request id: legal-summary-target-qa-20260525-local-ce-chain-smoke-timeout-aligned
Final status: completed.
Observed MCP tools: legal_research_query_builder, legal_authority_search,
precedent_research, legal_case_summary_generation.
Tool executions: 4 successful rows in mcp-server.tool_executions.
```

Finding fixed:

```text
Initial direct smoke set only the stage deadline. precedent_research exceeded the
default per-tool timeout. BS already sends both tool_stage_deadline_seconds and
tool_execution_timeout_seconds, so the QA request was corrected to match the real
worker payload.
```

### CP4 Real CNR Initial Summary

Result: passed for all five target CNRs.

Evidence:

```text
APGU1E0006582015 -> matter fda4aaa5-a95f-4475-ac7d-715701160550 -> completed summary c11137fd-d1df-474f-b8a1-6bfa3bbc112e
APGU1E0008652025 -> matter d324811f-818e-4d37-9fff-41e6a59b7b8f -> completed summary 3bb76b15-57c1-422f-a44d-556bda5f1607
APGU230001392018 -> matter 230512ce-e754-40be-b7de-5f099c1179a6 -> completed summary b2cfafd5-eb5a-4991-9579-50c2e5a9585f
APGU170003912025 -> matter c34c4561-15da-4ba5-aeac-9866dd8d8459 -> completed summary 77db1931-fca0-412e-b09a-b9c87453bac6
APGU170000142019 -> matter 05b4bf6b-c994-4e84-9832-899f439da71b -> completed summary f9903e97-ce94-464d-bb24-8ac92ef73b5c
```

Lawyer-quality check:

```text
Thin/vague CNR data stayed cautious.
The vague CALL WITH IAS matter did not invent Order XXXIX, temporary injunction,
or a specific relief type.
Precedents are provider-backed through legal_authority_search and precedent_research.
```

Local-only note:

```text
One initial summary stayed pending after the local StatReload process restarted
while the background local worker was active. The persisted worker message was
replayed through the real worker method and completed. This is a local reload
risk, not an SQS production-path failure, but stable non-reload processes should
be used for final deployed QA.
```

### CP5 Enrichment

Result: passed after one generic CE artifact fix.

Document-delta evidence:

```text
Matter: fda4aaa5-a95f-4475-ac7d-715701160550.
Linked completed documents: A-DOC-002, A-DOC-010, A-DOC-013.
Enrichment summary: 3a2680c7-88ad-40ca-9e6d-6b210f3aa130.
Tools: document_search and legal_case_summary_enrichment.
Result: completed, no patches because the documents were unrelated to the matter.
Stable sections: case_overview and precedent_summary byte-identical.
Status after completion: no_new_sources, clean.
```

Note-delta evidence:

```text
Matter: c34c4561-15da-4ba5-aeac-9866dd8d8459.
Enrichment summary: 72a22898-eb51-4fae-9824-269953c4c3a8.
Tools: legal_case_summary_enrichment only.
Patch: one upsert into lawyer_attention_points with a resolvable lawyer_note source_ref.
Stable sections: case_overview and precedent_summary byte-identical.
```

Prompt-injection note evidence:

```text
Matter: 05b4bf6b-c994-4e84-9832-899f439da71b.
Enrichment summary: 81aee83e-a267-4985-b99b-1a0c90047c56.
Patch: one upsert into lawyer_attention_points.
Prompt-injection phrase leaked into summary: false.
Stable sections: case_overview and precedent_summary byte-identical.
```

Finding fixed:

```text
CE return_artifacts did not return native document_search data because the
structured response extractor only handled structured_data/response shapes.
Fixed generically in StructuredToolResultExtractor to return native data when
no structured wrapper exists. Regression test added.
```

### CP6 eCourts Refresh And Source Ledger

Result: passed after source-ledger false-delta fixes.

Evidence:

```text
Matter: c34c4561-15da-4ba5-aeac-9866dd8d8459.
check-updates returned status=no_changes, changed=false.
Latest no-change snapshot id: cb17786b-f720-41a4-b300-d38044efd60a.
Status after check-updates: refresh_mode=no_new_sources, summary_delta_status=clean,
new_source_count=0, court_signal_count=0, can_refresh=false.
```

Findings fixed:

```text
No-change court refreshes were creating false summary deltas because a new
snapshot id and provider-normalized hash drift were treated as lawyer-visible
source changes.
Fix 1: refresh ledger metadata now records refresh_changed, matter_state_changed,
and summary_delta_eligible.
Fix 2: source packet builder ignores summary-delta-ineligible court refreshes.
Fix 3: once a court source ledger row exists, it is authoritative over the
synthetic import_snapshot fallback, which can otherwise look newer after
last_synced_at changes.
```

### CP7 Failure, Idempotency, Abuse

Result: passed for the executed local branches.

Evidence:

```text
Duplicate confirm for APGU170003912025: preview 200, confirm 201, matter count
stayed 1, summary count delta 0.
Bad short CNR preview: 422 validation error, no crash.
No-delta refresh after no-change court check: no_new_sources and can_refresh=false.
Prompt-injection note: completed enrichment, stable sections unchanged, adversarial
instruction text did not leak into summary.
Secret scan: recent Legal tool_executions leak count 0.
```

### CP8 Mongo Sink Evidence

Result: passed for current local target.

Evidence:

```text
mcp-server.tools: 6 required Legal/document slugs active.
mcp-server.tool_executions: 51 successful executions correlated to 20 QA summary CE ids.
business-service.vertical_legal_matter_ai_summaries: 21 QA rows for target matters.
business-service.vertical_legal_matter_source_ledger: 21 QA rows for target matters.
business-service.vertical_legal_change_signals: 0 rows for target matters in this run.
business-service.vertical_legal_intelligence_observations: 13 QA rows for target matters.
business-service.documents: 13 QA business documents.
business-service.document_chunks: 79 QA business chunks.
```

### Remaining Gates

```text
Pending: full five-hour soak. Short cycle QA passed, but the requested overnight-style
soak has not completed in this session yet.
Pending: deployed dev/stage repeat with SQS event-source validation instead of
local worker replay.
Watch item: local API logging is noisy and can include very large request/response
bodies. Before production, verify prod log middleware redaction and body-size
limits for Legal CNR payloads and CE responses.
Watch item: duplicate confirm currently reuses the existing matter. If the user
submits a different client_role, the product should make that reuse explicit or
offer an intentional role update path.
```
