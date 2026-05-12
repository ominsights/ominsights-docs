# QA Work 23: Legal Obligation Extraction Golden Path

Date: 2026-05-12
Status: Passed for the narrow Phase 2 golden path
Scope: Linked order PDF -> CE/MCP structured extraction -> BS validation -> lawyer review -> obligation ledger

## Verdict

Legal Phase 2 obligation extraction is ready for controlled Phase 3 readiness augmentation work.

Business Service remains the system-of-record gate. CE/MCP produce structured candidates only. Candidates are persisted only after BS validates document scope, source refs, dates, content, confidence, provenance, and idempotency. Nothing becomes trusted until the lawyer confirms or edits it.

## Browser Evidence

Matter tested:

- Matter: `Muppalla Anjaneyulu vs Karasala Sivaiah and 9 others`
- CNR: `APGU000054682016`
- Matter ID: `63dc9015-6af4-480f-9aa2-da403b87d55b`
- Linked order document: `doc_62d4bbd5b5bd`
- File: `2023-05-04_order-1.pdf`

Observed and fixed during QA:

- Legacy duplicate quick-capture obligations were hidden by read-path dedupe. UI count dropped from 5 to 2 before extraction.
- Initial CE typed failure was incorrectly surfaced as a 503. Fixed the BS adapter so CE structured failure envelopes return to the Legal service and complete the run as failed with zero candidates.
- MCP seeded tool initially had stale/missing multi-document resolution. Fixed `legal_order_obligation_extraction` seed metadata, multi-document resolver registration, tenant-scoped chunk lookup, and prompt evidence placeholders.
- CE initially wrapped tool output inside the prompt-safe tool envelope and did not expose `structured_data` to BS. Fixed CE raw JSON pass-through to unwrap MCP structured data and bypass final LLM synthesis.
- Repeated extraction after a failed base key could create timestamped retry runs and burn CE/MCP tokens again. Fixed BS replay of the latest completed/partial/pending run for the same matter/tool/document scope.

Passed browser flow:

1. Opened matter detail on the Obligations tab.
2. Clicked `Extract directions from orders`.
3. Extraction completed through BS -> CE `/v1/context-engine/extract` -> MCP `legal_order_obligation_extraction`.
4. Run `d2ba2335-c533-435d-b30a-da06fb1b42b6` returned `completed`, 1 candidate, no degradation.
5. UI showed one AI candidate with copy: `Needs lawyer review`, `AI candidate`, source `Page 1, Order paragraph`.
6. Clicked extraction again after restart. BS returned existing completed run `d2ba2335-c533-435d-b30a-da06fb1b42b6`; CE/MCP emitted no new extraction logs and no new candidate appeared.
7. Clicked `Confirm as court direction`.
8. UI changed from `1 pending review · 3 total` to `0 pending review · 3 total`.
9. Matter banner changed from `1 new court direction(s) found...` to `Matter is up to date.`
10. Confirmed obligation retained AI provenance, source document ID, source ref, model, run ID, and `review_state=confirmed`.

## Automated Verification

Business Service:

```bash
python3 -m pytest tests/business_mode tests/verticals/legal -q
# 229 passed

python3 -m py_compile adapters/context_engine_adapter.py api/verticals/legal/*.py api/v1/business_mode/*.py
# passed

make verify
# App loaded, 136 routes
```

Context Engine:

```bash
.venv/bin/python -m pytest context_engine/tests/test_structured_extraction_endpoint.py context_engine/tests/test_structured_extraction_passthrough.py context_engine/tests/test_mcp_client_active_tools.py -q
# 22 passed

.venv/bin/python -m py_compile context_engine/api/routers/structured_extraction.py context_engine/service/context_engine_service.py context_engine/client/mcp/client.py
# passed

make verify
# context-engine app loaded, 14 routes
```

MCP Server:

```bash
python3 -m pytest tests/executor/test_document_resolver.py tests/executor/test_document_search.py tests/executor/test_template_executor.py tests/test_legal_order_tool_contract.py -q
# 25 passed

python3 -m py_compile mcp_server/executor/resolvers/document_resolver.py mcp_server/executor/resolvers/__init__.py mcp_server/di/executor_container.py mcp_server/executor/template_executor.py scripts/seed_tools.py
# passed

make verify
# mcp-server import smoke passed
```

Admin Portal:

```bash
npm run build -- --configuration=production
# passed with existing SCSS budget warnings only
```

## Locked Product Rules

- CE/MCP never write matter state directly.
- `response_mode=raw_json` bypasses final LLM synthesis.
- MCP template output schema is enforced before BS consumes structured data.
- Exact `document_ids` scope is enforced; explicit empty scope never widens to all business documents.
- `token_budget` controls evidence/result/model-output limits where supported.
- BS rejects or downgrades weak AI candidates and persists no fabricated source refs.
- Supersession happens only after replacement success or partial success.
- Normal repeat after successful retry replays the existing run.

## Remaining Production Prerequisites

- Run `python3 -m scripts.seed_tools` against every target MCP database after tool metadata changes, then invalidate/restart the MCP tool cache before browser QA.
- Add async/polling extraction if real production P95 approaches front-door/API timeout.
- Add stale pending-run repair for interrupted synchronous requests.
- Add normalized usage-ledger cost units once CE/MCP return provider-cost details consistently.
- Add Phase 3 matter graph contract before CE readiness briefs or matter-scoped Ask AI use timeline, note, and obligation context.

## Final Inspector Addendum

Date: 2026-05-12

MCP seed activation was rerun locally:

```bash
cd /Users/yaswanthmuppala/Om_Projects/om-insights-mcp-servers
set -a; source /Users/yaswanthmuppala/Om_Projects/.env.local; set +a
MCP_MONGODB_DATABASE=mcp-server python3 -m scripts.seed_tools
# Seed complete: 5 tools seeded into 'mcp-server.tools'

curl -s -X POST 'http://127.0.0.1:8001/internal/cache/invalidate-tools?business_id=system-seed'
# {"success":true,"message":"Cache invalidated for business system-seed"}
```

Additional review outcomes:

- Found and fixed a seed-contract drift: `legal_order_obligation_extraction` declared `document_ids` but did not mark it required. The seed definition and contract test now require `document_ids`, and the active MongoDB tool definition shows `required: ["query", "document_ids"]`.
- Verified the active MongoDB tool definition for `legal_order_obligation_extraction` requires `document_ids`, accepts `token_budget`, and enforces the declared output schema.
- Verified CE API Gateway routes only expose `/v1/context-engine` and `/v1/context-engine/{proxy+}`; the MCP cache-invalidate listener rule is not exposed as an API Gateway route.
- Verified MCP template placeholders with a `:` suffix use default-empty substitution rather than Python `str.format`, so optional evidence placeholders do not raise missing-key errors.
- Verified MCP `_effective_max_tokens` takes the minimum of configured tool `max_tokens` and caller `token_budget`; callers cannot inflate tool output tokens above seed configuration.
- Verified CE raw structured extraction still bypasses final answer synthesis and returns MCP `structured_data` as the machine contract.
- Replaced a timestamp-based force-rerun suffix with a UUID suffix to avoid rare same-second idempotency collisions.

Additional verification:

```bash
cd /Users/yaswanthmuppala/Om_Projects/om-insights-business-service
python3 -m pytest tests/test_context_engine_adapter.py tests/verticals/legal/test_import_service.py tests/verticals/legal/test_repository_contract.py -q
# 45 passed

python3 -m py_compile adapters/context_engine_adapter.py api/verticals/legal/service.py api/verticals/legal/extraction_repository.py api/verticals/legal/extraction_validator.py api/verticals/legal/readiness_service.py
# passed

cd /Users/yaswanthmuppala/Om_Projects/om-insights-context-engine
.venv/bin/python -m pytest context_engine/tests/test_structured_extraction_endpoint.py context_engine/tests/test_structured_extraction_passthrough.py context_engine/tests/test_mcp_client_active_tools.py -q
# 22 passed

.venv/bin/python -m py_compile context_engine/api/routers/structured_extraction.py context_engine/service/context_engine_service.py context_engine/client/mcp/client.py infra/stacks/context_engine_stack.py
# passed

cd /Users/yaswanthmuppala/Om_Projects/om-insights-mcp-servers
python3 -m pytest tests/executor/test_document_resolver.py tests/executor/test_document_search.py tests/executor/test_template_executor.py tests/test_legal_order_tool_contract.py -q
# 25 passed

python3 -m py_compile mcp_server/executor/resolvers/document_resolver.py mcp_server/executor/template_executor.py scripts/seed_tools.py mcp_server/app.py
# passed

MCP_MONGODB_DATABASE=mcp-server python3 -m scripts.seed_tools
# Seed complete: 5 tools seeded into 'mcp-server.tools'

curl -s -X POST 'http://127.0.0.1:8001/internal/cache/invalidate-tools?business_id=system-seed'
# {"success":true,"message":"Cache invalidated for business system-seed"}
```

Smoke verification:

```bash
cd /Users/yaswanthmuppala/Om_Projects/om-insights-business-service && make verify
# App loaded, 136 routes

cd /Users/yaswanthmuppala/Om_Projects/om-insights-context-engine && make verify
# context-engine app loaded, 14 routes

cd /Users/yaswanthmuppala/Om_Projects/om-insights-mcp-servers && make verify
# mcp-server import smoke passed
```

Final inspector verdict: no P0/P1 trust-boundary defects found in the narrow golden path after seed/cache activation. The remaining issues are production-scale gates, not correctness-boundary blockers: async/polling extraction, stale pending-run repair, and normalized cost accounting.

## Phase 2 Plan Cleanup Addendum

Date: 2026-05-12

Follow-up review of unchecked Phase 2 plan items found three items that were already partially done but not reflected clearly, and two small product gaps worth closing before Phase 3 planning:

- `client_role`: create/import already captures the represented side. The `unknown` relevance fallback remains only for legacy or malformed data, so Phase 2 extraction can proceed without blocking on a new UX gate.
- Dismissed candidates: backend restore already existed; UI now loads dismissed candidates through `include_dismissed=true`, hides them from the active ledger, and exposes a dismissed-items restore section.
- Beta false-negative prompt: readiness packets already carried `Did we miss anything important?`; the matter detail readiness UI now surfaces it.
- `coverage_estimate`: added to the MCP legal order extraction output schema, BS `LegalSourceCoverage`, extraction query contract, candidate provenance/source coverage, and active seeded tool definition.
- Completeness copy: extraction messages and UI toast copy now say source coverage/review original order instead of implying all directions were found.

Verification:

```bash
cd /Users/yaswanthmuppala/Om_Projects/om-insights-business-service
python3 -m pytest tests/verticals/legal/test_import_service.py tests/verticals/legal/test_repository_contract.py tests/verticals/legal/test_router_contract.py -q
# 51 passed

python3 -m py_compile api/verticals/legal/models.py api/verticals/legal/service.py api/verticals/legal/repository.py api/verticals/legal/router.py api/verticals/legal/prompts.py
# passed

cd /Users/yaswanthmuppala/Om_Projects/om-insights-mcp-servers
python3 -m pytest tests/test_legal_order_tool_contract.py -q
# 1 passed

python3 -m py_compile scripts/seed_tools.py
# passed

MCP_MONGODB_DATABASE=mcp-server python3 -m scripts.seed_tools
# Seed complete: 5 tools seeded into 'mcp-server.tools'

curl -s -X POST 'http://127.0.0.1:8001/internal/cache/invalidate-tools?business_id=system-seed'
# {"success":true,"message":"Cache invalidated for business system-seed"}

cd /Users/yaswanthmuppala/Om_Projects/om-insights-admin-portal-ui/admin-portal
npm run build -- --configuration=production
# passed with existing SCSS budget warnings
```
