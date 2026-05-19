# CE/MCP Evidence Graph Design

Version: 1.0
Last updated: 2026-05-19
Status: Current Phase 1 implementation reference plus future provider design
Audience: OmInsights engineers, AI agents, product/architecture reviewers
Owners: Context Engine, MCP Server, Business Service

## How To Use This Document

Read this document before implementing evidence planning, artifact materialization, external evidence providers, or resolver changes in Context Engine or MCP Server.

Use it to review the design direction first. The durable operating rules are the accepted rules promoted into `.ai-playbooks/ce-mcp-playbook.md` and `.kiro/steering/context-engine.md`.

## Implementation Status

| Area | Current status on 2026-05-19 |
|---|---|
| CE evidence planning | Implemented as a contract-bound `EvidencePlan` step inside `MCPServerToolStageAdapter` after discovery/selection/preparation and before MCP provider execution. |
| Required evidence | Planned deterministically from selected tool `requires` metadata and trusted request/active-focus scope. Missing scope/provider/policy/budget produces explicit degraded states. |
| Optional evidence | Planned by LLM only when scoped, then strictly validated against selected tools, provider catalog, accepted artifacts, policy, and budget. CE does not guess optional uploaded-document evidence without scope. |
| Provider scope safety | CE validates that the selected provider can encode the exact scope. `document_ids=[]` is preserved only through providers that accept `document_ids`; blank IDs are not scope. |
| Node deduplication | Required and optional consumers sharing artifact/provider/source/scope reuse one provider node and merge target tools, budgets, and strongest sufficiency. |
| Sufficiency | Plan nodes carry `min_items`, `requires_citations`, and `on_insufficient`; required consumers block with `EVIDENCE_INSUFFICIENT` when provider output is below contract. |
| MCP execution | MCP remains the provider execution boundary. CE inserts planned provider calls and artifact materialization admits normalized `evidence_chunks` into consumer tools. |
| Uploaded documents | `document_search` is the first implemented evidence provider for `evidence_chunks`. |
| External providers | Legal precedent APIs, accounting ledgers, court/provider records, and additional vertical sources remain future provider implementations behind the same metadata and artifact contract. |

## 1. Decision Summary

OmInsights made evidence planning a first-class Context Engine decision inside the CE -> MCP tool stage.

The current runtime combines MCP tool metadata, `provides`, `requires`, `input_contract.accepted_context`, `document_search`, artifact materialization, trusted scope checks, and MCP execution envelopes with an explicit CE evidence decision layer.

The target architecture:

```text
Business Service owns product context and entitlements.
Context Engine owns evidence planning and sufficiency decisions.
MCP Server owns evidence-provider execution.
```

Context Engine should not directly read every evidence database or external API. CE should reason over compact planning context: tool contracts, source catalog, trusted scope, document inventory metadata, provider availability, tenant policy, and conversation context. MCP should execute selected evidence providers and return normalized evidence artifacts.

## 2. Problem Statement

The problem this design addresses is evidence being treated as input resolution instead of as a planned artifact.

Pre-Phase-1 behavior:

```text
Tool needs input -> MCP resolver tries to fill it -> resolver fetches document text -> tool runs
```

This causes several problems:

| Problem | Why it matters |
|---|---|
| Evidence decision is implicit | The system does not explicitly decide whether evidence is needed, which source to use, or whether ambiguity requires clarification. |
| Resolver guesses document intent | Historical problem: MCP query-to-`document_id` guessing could select the wrong uploaded document for ambiguous queries. Current direction is deterministic: MCP hydrates only explicit IDs; BS/CE must provide or plan trusted scope. |
| One evidence source dominates | Resolver logic primarily understands uploaded documents and cannot model external authorities, accounting ledgers, court records, or future vertical sources as first-class providers. |
| Full-text fallback is too blunt | Some paths resolve large document text when curated chunks would be cheaper, safer, and more relevant. |
| Tool needs are underspecified | `requires` and `accepted_context` exist, but optional evidence is not planned intelligently. |
| No standard evidence contract | Uploaded chunks, full document text, and future external API results do not yet share one normalized evidence-result shape. |
| Debuggability is weak | It is hard to answer: why this source, why these chunks, why no external provider, why no clarification. |

The core issue was not just retrieval quality. The core issue was that evidence was not a first-class planned object in CE.

## 3. Current Runtime Anchors

This design relies on current CE/MCP architecture, not a new service boundary.

| Current component | Current role | Design implication |
|---|---|---|
| CE Pre-LLM pipeline | Loads memory/KB, assembles `MCPContext`, executes MCP tools, builds prompt | Evidence planning should fit before tool execution and after context/scope loading. |
| CE `MCPServerToolStageAdapter` | Discovers, selects, prepares, executes, recovers, and postprocesses MCP tools | Evidence planning should refine selected tool calls and provider calls without bypassing this adapter boundary. |
| MCP tool catalog | Stores tool definitions and metadata | Evidence providers should remain catalog/tool metadata, not CE hardcoded routing. |
| MCP `document_search` | Provides `evidence_chunks` from uploaded documents | First provider to support the evidence graph. |
| MCP artifact materialization | Applies CE evidence plans and keeps compatibility auto-materialization for non-evidence artifacts | Evidence provider insertion now comes from the CE `EvidencePlan`. |
| MCP resolvers | Hydrate mechanical inputs like document text/id fields | Should shrink toward mechanical input enrichment, not semantic evidence planning. |
| Business Service | Owns business, matter, document metadata, entitlements, vertical records | Should expose compact planning context and concrete trusted scope, not raw evidence. |

Current code anchors:

| Area | Path |
|---|---|
| CE Pre-LLM profiles | `om-insights-context-engine/context_engine/pipeline/recipes/conversational_query/pre_llm_profile.py`, `om-insights-context-engine/context_engine/pipeline/recipes/structured_extraction/pre_llm_profile.py` |
| CE recipe DI containers | `om-insights-context-engine/context_engine/di/recipes/conversational_query.py`, `om-insights-context-engine/context_engine/di/recipes/structured_extraction.py` |
| CE MCP tool stage adapter | `om-insights-context-engine/context_engine/adapters/mcp_server/adapter.py` |
| CE artifact materialization | `om-insights-context-engine/context_engine/adapters/mcp_server/materialization/` |
| CE trusted evidence scope | `om-insights-context-engine/context_engine/scope/evidence_scope.py` |
| MCP tool model | `om-insights-mcp-servers/mcp_server/models/tool.py` |
| MCP gateway | `om-insights-mcp-servers/mcp_server/tools/tool_gateway.py` |
| MCP resolver chain | `om-insights-mcp-servers/mcp_server/executor/resolvers/` |
| MCP document search | `om-insights-mcp-servers/mcp_server/retrieval/document_search/` |
| Seeded MCP tool definitions | `om-insights-mcp-servers/scripts/tool_catalog/tools/*.json` |

## 4. Design Principles

| Principle | Rule |
|---|---|
| CE plans, MCP executes | Evidence decisions belong in CE. Provider execution belongs in MCP. |
| BS remains source of truth | CE/MCP do not persist business-facing state or own matter/document truth. |
| Metadata before raw data | CE should reason over source metadata and inventories before fetching expensive evidence. |
| No silent widening | Missing or empty explicit scope must not become "search all documents." |
| Clarify instead of guessing | Ambiguous evidence scope should produce a clarification/degraded state, not a confident wrong analysis. |
| Evidence is typed | Every evidence result should have source, scope, authority, freshness, excerpts, citations, confidence, and usage limits. |
| Optional evidence needs policy | A tool that can use evidence is not the same as a tool that must use evidence. CE decides when optional evidence helps. |
| LLM plans, code validates | LLM may reason about source choice. Deterministic code must validate provider, scope, policy, and budget. |
| Provider-neutral graph | Uploaded documents, precedent APIs, court data, accounting ledgers, and future sources should all fit the same graph shape. |

## 5. Target User Outcomes

### 5.1 Scoped matter analysis

User asks:

```text
What do I need to do before the next hearing for this matter?
```

Expected system behavior:

1. CE sees selected matter/project/document scope.
2. CE plans uploaded document evidence from scoped court orders/cause-list records.
3. CE executes `document_search` through MCP.
4. CE runs readiness/obligation tool only if evidence is sufficient.
5. CE returns action-oriented answer with source-backed readiness state.

### 5.2 General legal research

User asks:

```text
Find precedents on delay condonation in cheque bounce matters.
```

Expected system behavior:

1. CE determines uploaded document evidence is not required.
2. CE plans external legal authority evidence if provider is enabled.
3. CE executes precedent provider through MCP.
4. CE does not imply uploaded matter documents were reviewed.

### 5.3 Ambiguous document reference

User asks:

```text
Analyze the order and tell me the risk.
```

No document/project/matter scope is selected.

Expected system behavior:

1. CE detects missing executable evidence scope.
2. CE does not let resolver guess from all uploaded documents.
3. CE asks for clarification or returns a degraded response explaining that no scoped order was selected.

### 5.4 Optional evidence tool

User asks:

```text
What are common risks in eviction litigation?
```

Expected system behavior:

1. CE sees `legal_risk_analyzer` can use `evidence_chunks` but does not require it.
2. CE determines this is a general-risk question.
3. CE runs without uploaded evidence.
4. Answer explicitly says it is general risk framing, not matter-document analysis.

## 6. Proposed Architecture

```mermaid
flowchart TD
    UI["UI"] --> BS["Business Service query proxy"]
    BS --> CE["Context Engine"]
    BS --> BSC["BS Planning Context\nscope, document inventory, entitlements"]
    CE --> BSC
    CE --> EP["Evidence Planning Step"]
    EP --> EG["EvidenceGraph"]
    EG --> MCP["MCP Server"]
    MCP --> UP["Uploaded document provider\ndocument_search"]
    MCP --> EXT["External providers\nfuture Indian Kanoon, court APIs, ledgers"]
    MCP --> ER["Normalized EvidenceResult"]
    ER --> CE
    CE --> SUF["Evidence sufficiency check"]
    SUF --> TOOLS["MCP consumer tools"]
    TOOLS --> LLM["CE final synthesis"]
```

The key change is the CE evidence step:

```text
EvidencePlanningContext -> EvidenceGraph -> MCP provider execution -> EvidenceResult -> SufficiencyCheck
```

This replaces the historical implicit model:

```text
Missing tool input -> MCP resolver guesses/fetches -> tool executes
```

## 7. Service Ownership

| Concern | Business Service | Context Engine | MCP Server |
|---|---|---|---|
| Tenant, user, business, matter, project truth | Owns | Receives trusted context | Receives execution scope |
| Document metadata/inventory | Owns | Reads compact metadata through BS client | Reads document corpus for retrieval through approved corpus adapter |
| Evidence planning | Does not own | Owns | Does not own |
| Evidence provider catalog | Control-plane/source enablement owner | Reads provider/tool metadata | Owns runtime tool catalog |
| Evidence provider execution | Does not execute | Calls MCP | Owns |
| External provider credentials/entitlements | Owns product/connection state | Reads allowed/available status | Uses approved credential/runtime path |
| Evidence sufficiency | Does not own | Owns | Reports provider result quality |
| Business-facing persisted candidates | Owns | Produces candidates only | Produces tool output only |

## 8. Evidence Planning Context

CE should build an `EvidencePlanningContext` using compact metadata. This context is safe for LLM planning because it does not include full raw evidence.

```json
{
  "query": "What do I need to do before next hearing?",
  "domain": "legal",
  "business_id": "biz_123",
  "user_id": "user_123",
  "conversation_summary": "User is working on matter ABC.",
  "selected_tools": ["legal_readiness_augmentation"],
  "tool_contracts": [
    {
      "tool": "legal_readiness_augmentation",
      "requires": ["evidence_chunks"],
      "accepted_context": {
        "evidence_chunks": {
          "mode": "required",
          "max_items": 12,
          "max_tokens": 6000
        }
      }
    }
  ],
  "trusted_scope": {
    "project_id": "proj_123",
    "document_ids": ["doc_1", "doc_2"],
    "scope_source": "user_selected_project"
  },
  "source_catalog": [
    {
      "source_id": "uploaded_documents",
      "provider_tool": "document_search",
      "provides": ["evidence_chunks"],
      "source_type": "business_uploaded_documents",
      "authority": "user_uploaded",
      "requires_scope": ["document_ids", "project_id"],
      "supports_citations": true,
      "side_effect": "read",
      "latency_class": "fast"
    }
  ],
  "document_inventory": [
    {
      "document_id": "doc_1",
      "filename": "Order_2026_05_01.pdf",
      "document_type": "court_order",
      "date": "2026-05-01",
      "matter_label": "ABC v XYZ",
      "chunk_status": "ready"
    }
  ],
  "policy": {
    "external_sources_allowed": false,
    "max_provider_calls": 2,
    "max_evidence_tokens": 8000,
    "clarify_on_ambiguous_scope": true
  }
}
```

### Required Inputs

| Input | Source | Notes |
|---|---|---|
| User query | CE request | Already available. |
| Conversation/memory context | CE memory | Compact summary only. |
| Selected/intended tools | CE selection/request | Includes explicit `active_tools` and selected candidates. |
| Tool contracts | MCP discovery metadata | `requires`, `provides`, `accepted_context`, side effect, visibility, output schema. |
| Trusted scope | BS request/context, CE active focus | Must distinguish executable scope from passive hints. |
| Document inventory | BS narrow context endpoint | Metadata only, not full text. |
| Source catalog | MCP tool catalog plus BS source enablement | Provider capabilities, allowed domains, cost, latency, freshness. |
| Policy | BS/CE execution policy | Tenant/tier/source/cost/privacy limits. |

## 9. Evidence Source Catalog

Evidence providers should be modeled as tool/catalog capabilities, not hardcoded CE routing branches.

Example source catalog shape:

```json
{
  "source_id": "indian_legal_precedents",
  "provider_tool": "precedent_research",
  "provides": ["legal_authority_evidence"],
  "source_type": "external_legal_authority",
  "authority": "case_law",
  "jurisdiction": ["IN"],
  "requires_scope": [],
  "accepted_scope": ["legal_issue", "statute", "court", "jurisdiction"],
  "supports_citations": true,
  "freshness": {
    "mode": "provider_reported",
    "last_checked_at": "2026-05-19T00:00:00Z"
  },
  "policy": {
    "requires_tenant_enablement": true,
    "external_network": true,
    "cost_class": "metered"
  }
}
```

Initial provider set should be small:

| Provider | Source type | Provides | Phase |
|---|---|---|---|
| `document_search` | Uploaded business documents | `evidence_chunks` | Phase 1 |
| Future legal authority search | External legal authority | `legal_authority_evidence` | Later |
| Future court/cause-list provider | External court record | `court_record_evidence` | Later |
| Future accounting ledger provider | Business financial data | `ledger_evidence` | Later |

Do not start by building every source. Start by proving the graph on uploaded documents.

## 10. Evidence Graph Contract

The `EvidenceGraph` is a CE-owned plan. It is not raw evidence.

```json
{
  "graph_id": "eg_123",
  "status": "planned",
  "planning_mode": "hybrid_deterministic_llm",
  "target_tools": ["legal_readiness_augmentation"],
  "nodes": [
    {
      "node_id": "ev_1",
      "artifact_type": "evidence_chunks",
      "provider_tool": "document_search",
      "required": true,
      "reason": "legal_readiness_augmentation requires document evidence",
      "source_type": "business_uploaded_documents",
      "scope": {
        "document_ids": ["doc_1", "doc_2"],
        "scope_source": "user_selected_project"
      },
      "query": "next hearing obligations and pending compliance",
      "budget": {
        "max_items": 12,
        "max_tokens": 6000,
        "timeout_ms": 8000
      },
      "sufficiency": {
        "min_items": 2,
        "requires_citations": true,
        "on_insufficient": "block"
      }
    }
  ],
  "blocked": [],
  "warnings": []
}
```

### Graph Fields

| Field | Meaning |
|---|---|
| `target_tools` | Consumer tools the graph is supporting. |
| `nodes` | Evidence provider calls CE wants MCP to execute. |
| `required` | Whether the consumer tool may run without this evidence. |
| `reason` | Human/debuggable reason for the evidence decision. |
| `scope` | Trusted executable scope only. |
| `query` | Provider query, usually narrower than the user query. |
| `budget` | Cost/token/latency cap for this evidence node. |
| `sufficiency` | Minimum evidence quality needed before consumer execution/final synthesis. |
| `blocked` | Planned but disallowed/ambiguous provider calls. |
| `warnings` | Non-fatal planning warnings returned in `context_strategy`. |

## 11. Normalized Evidence Result

MCP provider tools should return evidence in a normalized artifact envelope.

```json
{
  "artifact_type": "evidence_chunks",
  "source_id": "uploaded_documents",
  "provider_tool": "document_search",
  "status": "success",
  "scope": {
    "document_ids": ["doc_1"],
    "scope_source": "user_selected_document"
  },
  "items": [
    {
      "evidence_id": "ev_item_1",
      "source_ref": {
        "document_id": "doc_1",
        "filename": "Order_2026_05_01.pdf",
        "page": 3,
        "chunk_id": "chunk_123"
      },
      "excerpt": "The respondent is directed to file compliance affidavit before the next date.",
      "relevance_reason": "Directly states pre-hearing compliance obligation.",
      "citation_label": "Order_2026_05_01.pdf, p. 3",
      "confidence": 0.86,
      "freshness": {
        "source_modified_at": "2026-05-01T00:00:00Z",
        "retrieved_at": "2026-05-19T12:00:00Z"
      }
    }
  ],
  "quality": {
    "item_count": 1,
    "sufficient": false,
    "insufficient_reason": "Only one relevant excerpt found; next hearing date not present."
  },
  "usage_limits": {
    "max_prompt_tokens": 2500
  }
}
```

### Evidence Result Rules

| Rule | Why |
|---|---|
| No provider-specific raw shape leaks into CE prompt builders | Keeps external providers swappable. |
| Every item has a source reference and citation label where possible | Legal/accounting answers need traceability. |
| Provider reports quality, CE decides sufficiency | MCP knows retrieval outcome; CE knows consumer need. |
| Raw chunk IDs stay observability/internal by default | Prompts need excerpts and citations, not retrieval internals. |
| Failed/empty evidence is still a typed result | Downstream can degrade or clarify explicitly. |

## 12. Planning Algorithm

Evidence planning should be hybrid.

### 12.1 Deterministic Skeleton

Code builds a skeleton before any LLM planner call:

1. Inspect selected/available consumer tools.
2. Read `requires`, `provides`, and `accepted_context`.
3. Identify mandatory artifacts.
4. Identify optional artifacts allowed by scope/policy.
5. Build candidate provider list from catalog metadata.
6. Validate trusted scope.
7. Apply source policy: tenant, tier, privacy, external network, cost, max calls.

If deterministic validation proves a required artifact is impossible, CE can skip the LLM planner and return a blocked/degraded state.

### 12.2 LLM Semantic Planning

The LLM planner receives compact metadata only. It decides:

| Decision | Example |
|---|---|
| Evidence needed? | General legal question may not need uploaded documents. |
| Evidence source | Uploaded document vs external authority vs both. |
| Evidence query | Convert user query into provider-specific retrieval query. |
| Optional evidence usefulness | Risk analysis may use scoped docs only if user selected a matter. |
| Ambiguity | Multiple candidate documents match "the order"; ask clarification. |
| Sufficiency expectation | Readiness tool needs current order/hearing evidence, not general law. |

The LLM output must be strict JSON and validated.

### 12.3 Deterministic Validation

After LLM planning:

1. Reject invented provider tools.
2. Reject forbidden external sources.
3. Reject scope widening.
4. Reject evidence nodes over policy budget.
5. Reject consumer tool execution if required evidence remains unsatisfied.
6. Convert ambiguous/low-confidence plans into clarification or degraded response.
7. Record the decision in `context_strategy.actual.evidence`.

## 13. CE Pipeline Placement

Proposed placement:

```text
Pre-LLM profile:
  1. context_needs
  2. context_loading
  3. context_plan_refinement
  4. mcp_context_assembly
  5. evidence_planning
  6. tool_execution               <-- executes evidence graph + consumer tools
  7. prompt_build
```

Why here:

| Placement | Reason |
|---|---|
| After context loading | CE needs memory, KB hints, active focus, and trusted scope. |
| After MCP context assembly | CE needs execution policy and request state. |
| Before tool execution | Evidence provider calls should be planned before consumer tools run. |
| Before prompt build | Prompt builder should receive normalized evidence, not resolver side effects. |

The implemented shape keeps `ToolExecutionStep` as the recipe step and performs evidence planning inside `MCPServerToolStageAdapter` after discovery/selection/preparation and before provider execution. Evidence provider insertion now comes from the CE `EvidencePlan`; compatibility auto-materialization remains only for non-evidence artifact paths.

## 14. MCP Execution Model

MCP should remain the execution engine.

MCP responsibilities:

| Responsibility | Detail |
|---|---|
| Provider execution | Execute `document_search`, future external legal APIs, ledger providers, etc. |
| Runtime validation | Validate tool input schema, side effect, timeout, idempotency, access, and provider-specific requirements. |
| Retrieval quality metadata | Return empty/partial/success status, source refs, citation labels, item counts, provider latency. |
| Execution logs | Correlate with `trace_id`, `query_id`, `execution_id`, evidence graph node id. |
| Mechanical input resolution | Fill simple fields where deterministic and scoped. |

MCP should not decide:

| Non-responsibility | Owner |
|---|---|
| Whether optional evidence is useful | CE |
| Whether uploaded docs vs external authority should be used | CE |
| Whether ambiguous scope should be clarified | CE |
| Whether evidence is sufficient for final answer | CE |
| Whether to persist business-facing candidates | BS |

## 15. Resolver Refactor Direction

Do not delete resolvers immediately. Shrink their authority.

| Resolver behavior | Target direction |
|---|---|
| Guessing document from all uploaded docs | Move to CE planning/clarification or remove for evidence consumers. |
| Fetching full document text by default | Replace with evidence chunks unless tool explicitly declares whole-document need. |
| Resolving explicit `document_id` to text | Keep as mechanical resolver if scoped and budgeted. |
| Multi-document full text injection | Keep only behind explicit tool contract and token budget. |
| External evidence calls in resolver | Do not add. External evidence should be provider tools. |

Short rule:

```text
Resolvers hydrate trusted inputs.
Evidence planners decide evidence.
Evidence providers retrieve evidence.
```

## 16. Tool Metadata Extensions

Current `requires`, `provides`, and `accepted_context` should remain, but optional evidence needs more policy.

Potential metadata extension:

```json
{
  "accepted_context": {
    "evidence_chunks": {
      "mode": "optional_when_scoped",
      "use_when": [
        "user asks about selected matter facts",
        "user asks for document-specific risk",
        "user asks for next-step readiness"
      ],
      "avoid_when": [
        "user asks general legal research",
        "no selected document/project/matter scope"
      ],
      "preferred_sources": ["uploaded_documents"],
      "max_items": 12,
      "max_tokens": 6000
    }
  }
}
```

Provider metadata extension:

```json
{
  "provides": ["evidence_chunks"],
  "provider_contract": {
    "source_id": "uploaded_documents",
    "source_type": "business_uploaded_documents",
    "authority": "user_uploaded",
    "requires_scope": ["document_ids", "project_id"],
    "supports_citations": true,
    "supports_probe": true,
    "side_effect": "read",
    "cost_class": "included"
  }
}
```

These metadata additions should be treated as runtime contract fields, not UI decoration.

## 17. Business Service Planning Context

CE needs a narrow BS context endpoint or existing request enrichment that provides metadata only.

Possible endpoint:

```text
GET /internal/v1/evidence/context
```

Input:

```json
{
  "business_id": "biz_123",
  "user_id": "user_123",
  "domain": "legal",
  "project_id": "proj_123",
  "matter_id": "matter_123",
  "document_ids": ["doc_1"]
}
```

Output:

```json
{
  "trusted_scope": {
    "document_ids": ["doc_1"],
    "project_id": "proj_123",
    "matter_id": "matter_123",
    "scope_source": "business_service_verified"
  },
  "document_inventory": [
    {
      "document_id": "doc_1",
      "filename": "Order_2026_05_01.pdf",
      "document_type": "court_order",
      "date": "2026-05-01",
      "status": "ready",
      "chunk_status": "ready"
    }
  ],
  "source_enablement": [
    {
      "source_id": "uploaded_documents",
      "enabled": true
    },
    {
      "source_id": "indian_legal_precedents",
      "enabled": false,
      "reason": "not_configured"
    }
  ],
  "policy": {
    "external_sources_allowed": false,
    "max_evidence_provider_calls": 2
  }
}
```

This endpoint should not return full document text or chunks.

## 18. Failure And Degradation States

Evidence planning must produce explicit states.

| State | Meaning | Runtime behavior |
|---|---|---|
| `planned` | Evidence graph is valid and executable | Execute provider nodes. |
| `no_evidence_needed` | Query/tool can proceed without evidence | Do not run evidence providers. |
| `clarification_required` | Evidence scope/source is ambiguous | Ask user to select document/source or provide details. |
| `blocked_by_policy` | Source is not allowed by tenant/tier/privacy policy | Return degraded explanation or use allowed source. |
| `missing_required_scope` | Required evidence tool lacks trusted scope | Skip consumer tool and report missing scope. |
| `provider_unavailable` | Evidence provider disabled/down/timed out | Degrade, retry if allowed, or ask user. |
| `insufficient_evidence` | Provider returned too little/low-quality evidence | Do not overclaim; answer with limitation or clarify. |

No state should silently become a confident answer based on guessed evidence.

## 19. Observability Contract

CE public/internal response metadata should include an evidence trace under `context_strategy.actual`.

Example:

```json
{
  "context_strategy": {
    "actual": {
      "evidence": {
        "status": "planned",
        "graph_id": "eg_123",
        "planner": "hybrid_deterministic_llm",
        "nodes": [
          {
            "node_id": "ev_1",
            "provider_tool": "document_search",
            "artifact_type": "evidence_chunks",
            "required": true,
            "scope_source": "user_selected_project",
            "status": "success",
            "item_count": 6,
            "sufficient": true
          }
        ],
        "warnings": []
      }
    }
  }
}
```

Debug questions this must answer:

| Question | Trace field |
|---|---|
| Why was evidence retrieved? | `reason`, `target_tools`, `required` |
| Why was evidence not retrieved? | `status`, `warnings`, `blocked` |
| Which source was used? | `source_id`, `provider_tool`, `source_type` |
| Was scope trusted? | `scope_source`, `document_ids`, `project_id` |
| Was evidence sufficient? | `sufficient`, `insufficient_reason` |
| Did external providers run? | `source_type`, `policy`, MCP execution logs |

## 20. Rollout Plan

### Phase 0: Document And Agree

Goal: agree on ownership, contracts, and non-goals.

Deliverables:

| Deliverable | Owner |
|---|---|
| Review this design | Product/architecture |
| Identify hard open questions | CE/MCP/BS |
| Decide first implementation slice | Engineering |

### Phase 1: Uploaded-Document Evidence Graph Only

Status: implemented in CE/MCP code paths on 2026-05-19.

Goal: prove CE evidence planning using existing `document_search`.

Scope:

| In scope | Out of scope |
|---|---|
| CE `EvidencePlanningContext` model | Indian Kanoon/external provider integration |
| CE `EvidenceGraph` model | Full resolver deletion |
| CE deterministic skeleton | New UI flows |
| LLM planner behind feature flag | Business persisted candidate changes |
| MCP normalized `evidence_chunks` envelope | Multi-source ranking |
| Evidence trace in `context_strategy` | Enforced production gating |

Acceptance criteria:

1. Required `evidence_chunks` tools receive evidence only through planned provider nodes.
2. Optional evidence tools run with evidence only when scoped and semantically useful.
3. Unscoped required evidence produces explicit degraded/clarification state.
4. No full-document text is injected unless the tool explicitly declares whole-document need.
5. Existing `document_search` behavior remains available as the first provider.

### Phase 2: Provider Catalog And Probe Support

Goal: make provider selection extensible.

Scope:

| In scope |
|---|
| Provider metadata fields in tool catalog |
| Cheap provider probe contract |
| Source enablement from BS |
| Better ambiguity detection using inventory/probes |

### Phase 3: External Evidence Provider

Goal: add one external provider without changing CE architecture.

Candidate:

```text
Indian legal authority provider -> legal_authority_evidence
```

Rules:

1. External provider executes in MCP.
2. Credentials/source enablement are controlled by BS/platform policy.
3. CE plans when to call it.
4. Evidence result uses normalized envelope.
5. Answers distinguish uploaded matter evidence from external authority.

## 21. Non-Goals

| Non-goal | Reason |
|---|---|
| CE directly reading all evidence databases | Violates service boundaries and recreates resolver sprawl inside CE. |
| Replacing MCP tool execution | MCP remains the execution engine. |
| Implementing Indian Kanoon first | The graph should be proven on current uploaded-document evidence before external APIs. |
| Building a general autonomous agent loop | This is a bounded evidence-planning step, not an open-ended multi-step agent. |
| Removing all resolvers immediately | Existing resolvers should be narrowed over time. |
| Treating matter ID as document evidence scope by itself | BS must resolve matter to concrete document/project scope before retrieval. |

## 22. Open Questions For Review

These are remaining rollout/design questions after the Phase 1 implementation.

| Question | Why it matters |
|---|---|
| Should CE ask clarification synchronously, or return a degraded answer with a source-selection prompt? | Affects UX and API response shape. |
| Should evidence planning run for every request or only when selected/available tools mention evidence artifacts? | Affects latency and cost. |
| What is the first normalized `EvidenceResult` schema version? | Prevents provider-specific result drift. |
| Do we need a BS evidence-context endpoint soon, or can current Phase 1 continue using existing filters plus MCP metadata only? | Determines how much document inventory/matter metadata CE can safely consider without vertical bleed. |
| Should the LLM planner be feature-flagged per tenant/domain after initial rollout? | Reduces rollout risk if optional evidence behavior needs staged enablement. |
| Should a later planner run before tool selection for evidence-source-aware tool routing? | Current implementation plans after selection; earlier planning could influence tool choice but has more blast radius. |
| Which tools should use `block` versus `degrade` when evidence is insufficient? | Legal readiness/extraction now block; optional risk/research degrade. Future tools need explicit metadata. |
| Which evidence result fields are safe to show to users? | Citation UX and privacy. |
| What external provider policy belongs in BS versus platform config? | Source enablement and billing. |

## 23. Proposed First Slice

The smallest high-value slice is:

```text
CE evidence planning for uploaded-document evidence only.
```

Why:

1. It addresses the current wrong-document/full-document/optional-evidence problem.
2. It reuses `document_search` as the first provider.
3. It does not require external API contracts.
4. It creates the graph/result/sufficiency contracts external providers will later use.
5. It moves semantic evidence decisions out of MCP resolvers without deleting existing safety paths immediately.

Recommended first-slice behavior:

| Scenario | Behavior |
|---|---|
| Tool requires `evidence_chunks` and scope exists | Plan `document_search` provider node. |
| Tool requires `evidence_chunks` and scope is missing | Block consumer tool and return explicit missing-scope warning/clarification. |
| Tool optionally accepts evidence and scope exists | LLM planner decides whether evidence helps. |
| Tool optionally accepts evidence and scope missing | Run without uploaded evidence unless user explicitly asks to analyze uploaded matter documents. |
| General legal research | Do not retrieve uploaded documents by default. |

## 24. Design Register

| Decision | Status | Rationale |
|---|---|---|
| Evidence planning belongs in CE | Accepted/implemented | CE owns orchestration, tool selection, prompt construction, and answer sufficiency. |
| MCP remains evidence executor | Accepted/implemented | MCP already owns tool execution, retrieval handlers, logs, and provider runtime. |
| BS provides compact planning context | Accepted for Phase 1 | BS owns product truth and entitlements; CE trusts concrete request filters and can later consume richer BS evidence context. |
| Start with uploaded-document provider | Accepted/implemented | Proves the graph with current runtime before adding external provider complexity. |
| Resolvers should shrink, not disappear immediately | Accepted | Existing tool paths still need compatibility while evidence graph becomes authoritative. |
