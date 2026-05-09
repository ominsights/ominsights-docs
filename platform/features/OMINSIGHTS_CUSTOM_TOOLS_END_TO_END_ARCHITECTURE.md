# OmInsights Custom Tools: End-to-End Architecture

Status: Phase 1 implementation contract and future integration architecture  
Last updated: 2026-04-28  
Owners: Admin Portal UI, Business Service, MCP Server, Context Engine  
Audience: engineers, AI agents, product maintainers, release reviewers

## 1. Purpose

This document defines the custom-tools architecture OmInsights is implementing now and the future-ready design it must preserve for OAuth/API integrations, external capabilities, and workflow expansion.

It is intentionally written as a target-state document. If code differs from this document, the code should be migrated toward this design unless a later signed-off architecture replaces it.

The product principle is simple:

```text
Non-technical users express business intent.
Business Service turns that intent into a safe tool contract.
CE and MCP execute the tool through the standard runtime path.
```

Custom tools are not saved prompts. They are first-class tool contracts.

## 2. Executive Decision

OmInsights will keep **Custom Tools** as the only user-facing concept.

The product will not expose "recipes" as a separate concept, separate runtime, or separate storage model. Starter presets may exist internally to help prefill a tool, but users should experience one simple action:

```text
Create Custom Tool
```

The design goal is not to maximize the number of tools users create. The design goal is to help users create fewer, higher-quality tools that produce trustworthy answers.

Quality beats quantity.

## 3. Build Scope: Now vs Future

### 3.1 Implementing Now

This is the implementation target for the immediate custom-tools hardening work.

| Area | Now |
|---|---|
| User-facing concept | Custom Tools only |
| Main UX | Basics -> Behavior -> Selection -> Review |
| User input | business purpose, instructions, examples, success criteria, document-use preference |
| Server quality boundary | draft before publish |
| Runtime field ownership | Business Service compiler |
| Publish rule | only validated tools enter `mcp-server.tools` |
| Enable rule | only validated published tools can be enabled |
| Execution type | MCP template tools |
| Data sources | user query plus optional document evidence |
| CE impact | no custom-tool authoring logic; normal tool orchestration only |
| MCP impact | execute valid tool documents through the standard registry/executor |
| External APIs | not implemented in phase 1, but data model must not block them |

### 3.2 Built For Future

These are not required for the first hardened custom-tools release, but the design must support them without rewriting CE or creating a second runtime.

| Area | Future |
|---|---|
| OAuth/API integrations | Business Service-owned connections and consent |
| External capabilities | connection capability registry |
| Runtime external calls | MCP external executor |
| Credential storage | AWS Secrets Manager or equivalent vault |
| Credential resolution | MCP runtime with short-TTL cache and revocation safety |
| Tool bindings | tool binds to a connection capability, not raw credentials |
| Writes/approvals | workflow path, not synchronous tool path |
| Discovery scaling | selection visibility policy to avoid selector noise |
| Connection health | active/degraded/expired/revoked model |
| Compiler growth | explicit rule engine per tool class |

## 4. Non-Negotiable Architecture

All custom tools must preserve one runtime path:

```mermaid
flowchart LR
    UI["Admin Portal UI\nCustom Tool UX"] --> BS["Business Service\nDraft, Validate, Compile, Publish"]
    BS --> TOOLS["MongoDB\nmcp-server.tools"]
    BS --> CACHE["MCP cache invalidation"]
    UI --> QUERY["Ask AI / Query Proxy"]
    QUERY --> CE["Context Engine\norchestration shell"]
    CE --> MCP["MCP Server\ndiscovery + execution"]
    MCP --> TOOLS
    MCP --> EXEC["Template / Native / Future External Executor"]
```

The runtime path should not care whether a tool originated from:

- a system seed
- a user-created custom tool
- an admin-created enterprise tool
- a future OAuth-backed external capability

At runtime, it is a tool document in the MCP catalog.

Global visibility is reserved for system-owned tools only. A tool without
`business_id` is not automatically global; it must also have `created_by:
"system"`. Every non-system tool must be scoped to a `business_id` or it is
treated as invalid/orphaned and excluded from discovery.

## 5. Product UX Target

### 5.1 User Mental Model

Users should think:

- "I want a reusable helper for this business task."
- "I want it to use my documents or not use my documents."
- "I want the answer to look like a checklist, memo, table, summary, or draft."
- "I want it to know when it should be used."

Users should not think:

- "What artifact does this tool require?"
- "What JSON schema should I write?"
- "What side-effect class is this?"
- "What OAuth scope does this provider require?"
- "How does CE select tools?"

### 5.2 Wizard Shape

The four-step shape is correct and should be hardened, not replaced by a complex recipe layer.

| Step | User-facing purpose | System output |
|---|---|---|
| Basics | What should this custom tool help with? | name, short description, long description, category, tags |
| Behavior | How should it answer? | user instructions, output format, document-use preference, success criteria |
| Selection | When should it be used? | selection hint, usage examples, similar-tool distinction |
| Review | Is it ready? | validation result, compiled summary, publish/enable readiness |

### 5.3 Prefill Philosophy

The system may help users by prefilling:

- category
- short description
- description draft
- output style
- example questions
- selection hint draft
- success criteria draft

But prefilled content is not trusted by default. The server validator remains authoritative.

Prefill helps users move faster. Validation protects answer quality.

## 6. Service Ownership

| Service | Owns | Must not own |
|---|---|---|
| Admin Portal UI | thin authoring UX, review state, enable/disable actions, Ask AI preselection | runtime contract generation, credentials, provider API calls |
| Business Service | drafts, validation, compiler, publisher, limits, tenant ownership, future connections/auth/capabilities | LLM orchestration, MCP execution logic |
| MCP Server | registry, discovery, native/template execution, future external executor, execution logs | business-facing CRUD, OAuth consent UX, business policy |
| Context Engine | query orchestration, tool discovery, active-tool validation, artifact scheduling, LLM/tool execution | authoring, credentials, provider-specific behavior |

The clean split:

```text
Business Service decides what is allowed to become a tool.
MCP executes valid tools.
CE orchestrates available tools.
```

## 7. Phase 1 End-to-End Flow

### 7.1 Authoring and Publishing

```mermaid
sequenceDiagram
    participant U as User
    participant UI as Admin Portal UI
    participant BS as Business Service
    participant VAL as ToolQualityValidator
    participant COMP as ToolCompiler
    participant PUB as ToolPublisher
    participant MDB as MongoDB mcp-server.tools
    participant MCP as MCP Server

    U->>UI: Fill Basics / Behavior / Selection
    UI->>BS: Save draft
    BS->>VAL: Validate user-facing draft
    VAL-->>BS: readiness result + actionable issues
    BS-->>UI: draft + validation status
    U->>UI: Review and publish
    UI->>BS: Publish custom tool
    BS->>VAL: Final validation
    BS->>COMP: Compile runtime tool document
    COMP-->>BS: MCP-compatible tool document
    BS->>PUB: Publish disabled tool
    PUB->>MDB: Upsert into mcp-server.tools
    PUB->>MCP: Invalidate tool cache
    BS-->>UI: Published disabled custom tool
```

Rules:

- incomplete tools stay as Business Service drafts
- invalid tools do not enter `mcp-server.tools`
- published tools start disabled
- enabling a tool requires the latest validation to pass

### 7.2 Ask AI Execution

```mermaid
sequenceDiagram
    participant U as User
    participant UI as Ask AI
    participant BS as Query Proxy
    participant CE as Context Engine
    participant MCP as MCP Server
    participant MDB as mcp-server.tools

    U->>UI: Select enabled custom tool and ask
    UI->>BS: POST /v1/query with active_tools
    BS->>CE: Forward authenticated query
    CE->>MCP: get_available_tools(domain, tier, business_id)
    MCP->>MDB: Load visible tools
    MCP-->>CE: Tool definitions
    CE->>CE: Validate active_tools
    CE->>CE: Auto-materialize required providers if needed
    CE->>MCP: execute_tool
    MCP->>MCP: Run template executor
    MCP-->>CE: Tool result
    CE-->>BS: Typed response envelope
    BS-->>UI: Response
```

Phase 1 custom tools are explicitly user-selected. Broad automatic selection can be revisited only after quality, visibility, and telemetry prove safe.

## 8. Production Tool Quality Standard

The MCP catalog quality bar is defined by production-grade system tools. A publishable custom tool must be closer to a system tool than to a free-form prompt.

### 8.1 Required Quality Fields

A publishable custom tool must include:

- `name`
- `short_description`
- `description`
- `category`
- `selection_hint`
- `usage_examples` with at least two realistic examples
- `similar_tools_note` when overlap risk exists
- `output_format_hint`
- `success_criteria`
- `input_schema`
- `input_contract`
- `requires`
- `provides`
- `output_artifacts`
- `timeout_class`
- `side_effect`
- `implementation_type`
- `implementation.type`
- `implementation.prompt_template`
- `enabled`
- `business_id`
- `created_by`

### 8.2 Consumer vs Producer Tools

Most phase 1 user-authored tools are consumers. They use request context and/or document evidence, but they do not create reusable artifacts for other tools.

Consumer tools must still declare that intentionally:

```json
{
  "contract_role": "consumer",
  "requires": ["evidence_chunks"],
  "provides": [],
  "output_artifacts": {}
}
```

Future producer tools must declare:

```json
{
  "contract_role": "producer",
  "provides": ["custom_artifact_name"],
  "output_artifacts": {
    "custom_artifact_name": {
      "schema_version": "custom_artifact.v1",
      "source_path": "data",
      "promptable": true,
      "cacheable": true
    }
  }
}
```

Do not silently omit `provides` or `output_artifacts`.

Request-only consumer tools must not expose `document_id`, `document_text`, or `evidence_chunks` in `input_schema`. MCP resolvers use schema fields to decide whether document resolution is allowed; advertising document fields on a request-only tool can attach unrelated uploaded documents, increase latency, and contaminate the answer.

### 8.3 Quality Rejection Examples

Reject or keep as draft when:

- the tool purpose is vague
- examples are missing
- success criteria are generic
- any user-authored selector or prompt field asks the model to ignore system instructions
- usage examples contain prompt-injection text or credential-like values
- document use is enabled but evidence placeholders are missing
- document use is disabled but the stated job clearly depends on documents
- selection hint overlaps a system tool without clear distinction
- the output format is unsupported
- token budget is likely to exceed the configured model limit
- user text contains secrets, API keys, passwords, or credentials

## 9. Business Service LLD

Business Service is the custom-tool control plane.

Phase 1 module structure:

```text
models/custom_tools.py
repositories/custom_tool_draft_repository.py
repositories/custom_tool_repository.py
services/custom_tool_service.py
services/custom_tools/
  compiler.py
  validator.py
  publisher.py
```

The facade service owns lifecycle orchestration. Compiler, validator, and
publisher stay separate so future external-capability rules can grow without
turning the service into a large conditional block.

### 9.1 Draft Service

Owns:

- create/update draft
- save partial progress
- return validation status
- load draft for edit
- compare draft against published version

Does not write incomplete tools to `mcp-server.tools`.

### 9.2 Tool Quality Validator

Owns:

- required field completeness
- prompt placeholder checks
- document-context consistency
- token budget checks
- duplicate/near-duplicate warnings
- prompt override detection
- credential/secret leakage detection
- output format support
- future connection authorization checks

Validator responses should be structured:

```json
{
  "ready_to_publish": false,
  "score": 78,
  "blocking_issues": [
    {
      "field": "usage_examples",
      "code": "TOO_FEW_EXAMPLES",
      "message": "Add at least two realistic questions users would ask this tool."
    }
  ],
  "warnings": [
    {
      "field": "selection_hint",
      "code": "OVERLAPS_SYSTEM_TOOL",
      "message": "This may overlap Document Analyzer. Clarify when this custom tool should be preferred."
    }
  ]
}
```

### 9.3 Tool Compiler

Owns deterministic generation of runtime fields:

- prompt template
- input schema
- input contract
- `requires`
- `provides`
- `output_artifacts`
- timeout class
- side-effect class
- implementation block
- future connection bindings
- future `execution_target`

The compiler must not use an LLM to invent runtime-critical fields.

The compiler may use safe deterministic rules and trusted starter presets.

### 9.4 Tool Publisher

Owns:

- final validation before publish
- upsert into `mcp-server.tools`
- publish versioning
- setting `enabled: false` on first publish
- enable/disable rules
- MCP cache invalidation
- audit event emission

Publishing and enabling are separate decisions.

### 9.5 Policy

Owns:

- feature flag
- plan limits
- business/user authorization
- enterprise controls
- future external integration entitlement
- future workflow entitlement

## 10. Compiler Rule Engine

The compiler should be a small explicit rule engine, not an expanding if/else chain.

### 10.1 Tool Classes

| Tool class | Phase | Requires | Side effect | Execution target |
|---|---|---|---|---|
| `request_only_template` | now | `request_context` | `read` | `tool` |
| `document_template` | now | `evidence_chunks` | `read` | `tool` |
| `hybrid_document_template` | now/future | `request_context`, `evidence_chunks` | `read` | `tool` |
| `external_read` | future | `connection_data` | `external_read` | `tool` |
| `hybrid_external_read` | future | `evidence_chunks`, `connection_data` | `external_read` | `tool` |
| `external_write` | future | provider-specific | `external_write` | `workflow_step` only |

### 10.2 Hard Compiler Rules

1. If `use_document_context = true`, compile `requires` with `evidence_chunks`.
2. If `use_document_context = true`, prompt template must include evidence slots.
3. If `use_document_context = false`, do not require evidence artifacts.
4. If a tool binds to external read capability, compile side effect as `external_read`.
5. If a tool binds to external write capability, refuse `execution_target = tool`.
6. If a user-provided instruction tries to override system/developer instructions, block publish.
7. If credentials appear in user fields, block publish.
8. If a custom tool overlaps a system tool, require a `similar_tools_note`.
9. If output style is unsupported, block publish.
10. If token budget is unsafe, block publish or require narrowing.

### 10.3 No LLM-Owned Runtime Contracts

LLMs may help draft user-facing suggestions in the future, but the saved runtime contract must come from deterministic code and trusted policy:

- no LLM-invented `requires`
- no LLM-invented OAuth scopes
- no LLM-invented side effects
- no LLM-invented credential mappings
- no LLM-invented workflow/write classification

## 11. Published Tool Document Shape

A published custom tool must remain compatible with the MCP `Tool` model.

```json
{
  "_id": "custom_{business_id}_{slug}",
  "slug": "custom_{business_id}_{slug}",
  "name": "Revenue Change Explainer",
  "description": "Explains revenue changes using uploaded evidence and business-specific instructions.",
  "short_description": "Explain revenue changes with evidence.",
  "vertical": "all",
  "category": "analysis",
  "tier": "free",
  "tags": ["custom", "business-specific"],
  "usage_examples": [
    "Explain why revenue changed this month.",
    "Summarize the biggest drivers in this report."
  ],
  "selection_hint": "Use when the user asks to explain revenue movement, business performance changes, or drivers behind financial results.",
  "similar_tools_note": "Use financial_analyzer for formal financial statement analysis; use this custom tool for this business's preferred revenue explanation style.",
  "output_format_hint": "structured_report",
  "success_criteria": "Answer names likely drivers, cites available evidence, and separates facts from assumptions.",
  "contract_role": "consumer",
  "requires": ["evidence_chunks"],
  "provides": [],
  "input_schema": {
    "type": "object",
    "properties": {
      "query": {
        "type": "string",
        "description": "The user's question."
      },
      "evidence_chunks": {
        "type": "string",
        "description": "Query-ranked document evidence supplied by Context Engine."
      }
    },
    "required": ["query"]
  },
  "input_contract": {
    "accepted_context": {
      "evidence_chunks": {
        "target_arg": "evidence_chunks",
        "required": true,
        "max_items": 8,
        "max_tokens": 6000,
        "prefer": "query_ranked"
      }
    }
  },
  "output_artifacts": {},
  "timeout_class": "slow",
  "side_effect": "read",
  "implementation_type": "template",
  "implementation": {
    "type": "template",
    "prompt_template": "User query: {query}\n\nEvidence:\n{evidence_chunks:}\n\nInstructions:\n...",
    "model": "default",
    "temperature": 0.2,
    "max_tokens": 1200
  },
  "selection_visibility": "explicit_only",
  "authoring": {
    "mode": "guided",
    "source": "custom_tool_wizard",
    "starter_id": null,
    "starter_version": null,
    "compiler_version": "custom_tool_compiler.v1",
    "config": {
      "use_document_context": true,
      "output_style": "structured_report",
      "business_instructions": "Focus on revenue drivers and client-ready wording."
    },
    "compiled_at": "2026-04-28T00:00:00Z"
  },
  "enabled": false,
  "deprecated": false,
  "business_id": "business_123",
  "created_by": "user_123"
}
```

## 12. Selection Visibility

As custom and external tools grow, CE must not receive every possible tool as equal selector context.

Use `selection_visibility` as a formal policy:

| Visibility | Meaning | Typical tools |
|---|---|---|
| `auto_selectable` | eligible for normal LLM tool selection | high-quality system tools |
| `query_scoped` | eligible only after prefiltering by query/domain/capability | future external read capabilities |
| `explicit_only` | runs only when user or workflow explicitly selects it | user-created custom tools |
| `hidden` | not visible to CE selection or UI picker | disabled/deprecated/internal tools |

Phase 1 user-created custom tools should default to:

```json
{
  "selection_visibility": "explicit_only"
}
```

This avoids selector noise while still letting users intentionally invoke their custom tools.

CE must rely on `selection_visibility` for selection policy. Do not add name-prefix checks such as `custom_` to selection logic; those create hidden ceilings where a future high-quality custom or external tool cannot become auto-selectable even after the compiler and governance layer approve it.

## 13. Future External API/Auth Architecture

External integrations are built around:

```text
Connection -> Capability -> Binding -> Tool or Workflow Step
```

### 13.1 Ownership Split

| Concern | Owner |
|---|---|
| OAuth consent UI | Admin Portal + Business Service |
| OAuth callback and token exchange | Business Service |
| Secret reference storage | Business Service |
| Secret values | AWS Secrets Manager or equivalent vault |
| Connection CRUD | Business Service |
| Capability registry | Business Service |
| Business/user authorization | Business Service |
| Runtime credential resolution | MCP Server |
| External API execution | MCP Server |
| Query orchestration | Context Engine |

### 13.2 Connection Model

Future Business Service collection:

```json
{
  "connection_id": "conn_123",
  "business_id": "business_123",
  "provider": "quickbooks",
  "display_name": "Main QuickBooks Account",
  "auth_type": "oauth2",
  "credentials_secret_ref": "arn:aws:secretsmanager:...",
  "refresh_secret_ref": "arn:aws:secretsmanager:...",
  "scopes": ["invoices.read", "customers.read"],
  "status": "active",
  "health": {
    "state": "active",
    "last_checked_at": "2026-04-28T00:00:00Z",
    "last_error_code": null,
    "last_error_message": null
  },
  "credential_version": 7,
  "created_at": "2026-04-28T00:00:00Z",
  "last_used_at": null,
  "expires_at": "2026-04-29T00:00:00Z"
}
```

### 13.3 Capability Model

Capabilities describe what a connection can do. They are not credentials.
They are provider-scoped, not connection-scoped. A provider such as QuickBooks
defines capabilities like `quickbooks.read_invoices`; a business connection is
the authenticated account that may be authorized to use those capabilities.

The capability registry can begin as code/config. If provider count, provider
versioning, or enterprise customization grows, move it into a Business
Service-owned collection without changing CE.

```json
{
  "provider": "quickbooks",
  "capability_id": "read_invoices",
  "display_name": "Read invoices",
  "operation": "external_read",
  "required_scopes": ["invoices.read"],
  "timeout_class": "external_read",
  "side_effect": "external_read",
  "execution_target": "tool",
  "request_contract": {},
  "response_contract": {}
}
```

### 13.4 Binding Model

A tool binds to a capability, not raw credentials.

```json
{
  "bindings": [
    {
      "kind": "connection_capability",
      "connection_id": "conn_123",
      "capability_id": "read_invoices",
      "required_scopes": ["invoices.read"],
      "safety_class": "external_read"
    }
  ]
}
```

Revoking a connection should automatically make all dependent bindings unavailable.

## 14. External Integration Scaling Invariants

These are hard architectural rules before OmInsights ships many external integrations.

### 14.1 External Writes Compile to Workflows

Any binding with `side_effect = "external_write"` must compile to:

```json
{
  "execution_target": "workflow_step"
}
```

It must not compile to a synchronous Ask AI tool.

Writes need approval, idempotency, retry semantics, audit trails, and async status. Those belong in workflows.

### 14.2 MCP Credential Cache

MCP may cache resolved credentials for a short TTL to avoid a Secrets Manager latency cliff.

Required cache properties:

- key by `connection_id`
- include `credential_version` in the cache key or validation check
- short TTL, for example 5 minutes
- invalidate on revoke, refresh, disconnect, or secret rotation
- never log secret values
- fail closed when cache validation is uncertain

CE should remain unaware of credential caching.

### 14.3 Connection Health Preflight

MCP should check connection status before external execution.

Connection states:

- `active`
- `degraded`
- `expired`
- `revoked`

Execution behavior:

- `active`: execute
- `degraded`: execute only if policy allows, include warning
- `expired`: fail fast with reconnect action
- `revoked`: fail fast with access removed action

The user should see actionable messages such as:

```text
Your QuickBooks connection has expired. Reconnect it in Settings to use this tool.
```

### 14.4 Tiered Tool Discovery

Tool discovery must avoid flooding CE's selector prompt as external capabilities grow.

Use `selection_visibility`:

- `auto_selectable` for trusted system tools
- `query_scoped` for future external read tools after prefiltering
- `explicit_only` for user-created custom tools
- `hidden` for disabled/internal tools

### 14.5 Compiler as Rule Engine

The compiler must use explicit testable rules per tool class:

- request-only
- document
- hybrid document
- external read
- hybrid external read
- external write -> workflow only

Every rule should have integration tests that validate:

- compiled runtime fields
- validation failures
- side-effect classification
- selection visibility
- timeout class
- bindings
- publish/enable behavior

## 15. Tool vs Workflow Boundary

Decision rule:

```text
If the user would expect approval, retry, notification, audit, or async status, it is a workflow.
If it is a bounded read that returns data or empty result, it can be a tool.
```

Examples:

| User need | Target |
|---|---|
| Search my uploaded documents | tool |
| Analyze this contract for risk | tool |
| Pull open invoices and summarize overdue amounts | tool, if fast and read-only |
| Pull invoices, compare terms, and email a client | workflow |
| Create invoice | workflow |
| Update CRM record | workflow |
| Send notice to customer | workflow |

This protects Ask AI from becoming an unsafe write-execution surface.

## 16. API Contracts

### 16.1 Draft APIs

Recommended phase 1 endpoints:

```text
GET    /v1/businesses/me/custom-tool-drafts
POST   /v1/businesses/me/custom-tool-drafts
GET    /v1/businesses/me/custom-tool-drafts/{draft_id}
PUT    /v1/businesses/me/custom-tool-drafts/{draft_id}
POST   /v1/businesses/me/custom-tool-drafts/{draft_id}/validate
POST   /v1/businesses/me/custom-tool-drafts/{draft_id}/publish
DELETE /v1/businesses/me/custom-tool-drafts/{draft_id}
```

Responses should use the Business Service envelope:

```json
{
  "success": true,
  "data": {}
}
```

### 16.2 Published Tool APIs

```text
GET    /v1/businesses/me/custom-tools
GET    /v1/businesses/me/custom-tools/{tool_id}
POST   /v1/businesses/me/custom-tools/{tool_id}/toggle
DELETE /v1/businesses/me/custom-tools/{tool_id}
GET    /v1/businesses/me/tool-catalog
```

Update behavior should prefer editing a draft derived from the published tool, then republishing.

### 16.3 Future Connection APIs

```text
GET    /v1/businesses/me/connections
POST   /v1/businesses/me/connections/{provider}/start-oauth
GET    /v1/businesses/me/connections/{provider}/callback
POST   /v1/businesses/me/connections/{connection_id}/refresh
POST   /v1/businesses/me/connections/{connection_id}/disconnect
GET    /v1/businesses/me/connections/{connection_id}/capabilities
```

Connection APIs belong to Business Service, not MCP.

## 17. Storage Model

### 17.1 Phase 1 Collections

| Database | Collection | Purpose |
|---|---|---|
| `business-service` | `custom_tool_drafts` | incomplete and editable custom-tool drafts |
| `mcp-server` | `tools` | validated published system/custom tools |
| `mcp-server` | `tool_executions` | MCP execution logs |
| `business-service` | `businesses` | business plan/domain/ownership source |

### 17.2 Future Collections

| Database | Collection | Purpose |
|---|---|---|
| `business-service` | `connections` | OAuth/API connection control-plane records |
| `business-service` | `connection_capabilities` | provider capability registry if not purely code/config |
| `business-service` | `connection_audit_events` | consent, revoke, refresh, failure events |
| workflow service or BS | `workflow_runs` | future async workflow state |

### 17.3 Existing Tool Migration

Existing custom tools that were created before draft publishing remain valid
runtime tools if they already satisfy the quality gate. On first edit, Business
Service should create a draft with `source_tool_id` pointing at the published
tool, then republish through the same validator/compiler path.

Migration rule:

- do not rewrite existing published tools blindly
- validate before enable if an old tool is disabled and the user tries to turn it on
- when an old tool is edited, recompile it into the current contract shape
- preserve analytics, `created_at`, `business_id`, and `created_by`
- increment the published tool patch version on every successful edit publish

## 18. Observability

### 18.1 Business Service Logs

Log:

- draft creation/update
- validation score and blocking issue codes
- publish attempts
- publish blocks
- enable/disable attempts
- limit enforcement
- MCP cache invalidation
- future connection consent/revoke/refresh events

### 18.2 MCP Logs

Log:

- tool discovery result counts
- selection visibility filtering
- execution route
- execution latency
- template errors
- external provider errors
- credential resolution status without secret values
- connection health fast-fail reasons

### 18.3 Context Engine Logs

Log:

- available tools after discovery
- active tools received
- invalid active tool warnings
- MCP discovery retry/reset events after stale persistent transport sessions
- provider auto-materialization
- tool execution timeouts
- degraded-mode decisions

### 18.4 Audit Events

Audit:

- custom tool published
- custom tool enabled/disabled
- custom tool deleted
- connection authorized
- connection revoked
- external write workflow approved
- external write workflow executed

## 19. Failure Modes

### 19.1 Draft Cannot Publish

Expected behavior:

- keep draft
- show blocking issues
- do not write to `mcp-server.tools`

### 19.2 Published Tool Cannot Enable

Expected behavior:

- block enablement
- return validation errors
- do not expose in Ask AI

### 19.3 Tool Runs but Evidence Is Missing

Expected behavior:

- CE attempts provider auto-materialization when `requires` declares evidence
- if evidence is empty, response should say evidence was unavailable
- do not hallucinate document-backed claims

### 19.4 MCP Restart During Live CE Traffic

Expected behavior:

- CE detects a discovery timeout against a stale persistent MCP session
- CE resets the MCP transport once
- CE retries tool discovery within the remaining request budget
- explicit custom-tool queries either execute the selected tool or return a clear tool-discovery warning
- CE must not silently degrade an explicit tool request into a plain LLM answer without telemetry

This protects the main Ask AI path during MCP deploys, local restarts, and connection churn.

### 19.5 External Connection Expired

Future expected behavior:

- MCP fails fast
- no provider call is attempted
- user gets reconnect guidance
- connection health is updated

### 19.6 Provider Outage

Future expected behavior:

- fail gracefully
- no secret leakage
- mark connection/provider degraded when repeated
- return user-actionable message

## 20. Rollout Rules

Phase 1 rollout requires:

- frontend flag
- backend flag
- per-tier limits
- draft validation
- publish validation
- enable validation
- smoke test: draft -> publish -> enable -> Ask AI query
- Mongo verification: published tool in `mcp-server.tools`
- MCP verification: tool catalog discovery
- CE verification: active tool execution

Future integration rollout additionally requires:

- OAuth consent test
- revoke test
- refresh test
- expired-token test
- capability authorization test
- credential-cache invalidation test
- provider outage test
- tool-vs-workflow compile test

## 21. Non-Goals

Do not build:

- a user-facing recipe product
- a separate recipe runtime
- a separate custom-tool execution path
- CE branches per integration provider
- raw credential editing in UI
- arbitrary external API calls from user text
- external writes as synchronous Ask AI tools
- tool publishing without validation
- broad auto-selection of low-confidence custom tools

## 22. Signoff Checklist

Before approving implementation, confirm:

1. Custom Tools is the only user-facing concept.
2. Incomplete tools stay in Business Service drafts.
3. Only validated tools enter `mcp-server.tools`.
4. Publish and enable are separate gates.
5. Runtime-critical fields are generated deterministically.
6. Users never edit `requires`, `provides`, `input_contract`, `side_effect`, or credentials.
7. CE remains a vertical-agnostic orchestration shell.
8. MCP remains the execution engine.
9. Business Service owns authoring, policy, and future auth control plane.
10. External writes compile to workflows, not tools.
11. Credential caching is short-lived and revocation-safe.
12. Tool discovery has visibility controls.
13. Connection health has explicit states and fast-fail behavior.
14. The compiler is rule-based and testable by tool class.

## 23. Final Architecture Position

The winning architecture is not "recipes plus tools." It is:

```text
Custom Tool UX
  -> Business Service draft, quality gate, compiler, publisher
  -> MCP-compatible tool document
  -> standard CE/MCP execution path
  -> future connection capabilities through BS-owned auth and MCP-owned adapters
  -> workflows for writes, approvals, retries, and long-running work
```

This preserves the vertical-agnostic shell while allowing OmInsights to go deep by vertical, document type, business preference, and future external system integrations.
