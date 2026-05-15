# OmInsights Workflow Engine — Architecture & Design

> **Version:** 2.0.0  
> **Date:** March 2026  
> **Status:** DESIGN PHASE — Not yet implemented  
> **Purpose:** Define the architecture of a config-driven, vertical-agnostic Workflow Engine that orchestrates multi-step, multi-tool workflows through the existing Context Engine  
> **Note:** This is a future feature (Phase 3, Month 7-12). The current system supports single-tool queries. See `../OMINSIGHTS_PLATFORM_ARCHITECTURE.md` for what's actually built.

---

## Table of Contents

1. [Design Philosophy](#1-design-philosophy)
2. [How It Fits into OmInsights](#2-how-it-fits-into-ominsights)
3. [Core Architecture](#3-core-architecture)
4. [Non-Negotiable Runtime Contracts](#4-non-negotiable-runtime-contracts)
5. [Workflow-as-Data: MongoDB Schema](#5-workflow-as-data-mongodb-schema)
6. [Workflow Versioning & Execution Pinning](#6-workflow-versioning--execution-pinning)
7. [The Execution Lifecycle](#7-the-execution-lifecycle)
8. [Node Types & Node Adapters](#8-node-types--node-adapters)
9. [State Management (Four-Layer Separation)](#9-state-management-four-layer-separation)
10. [Guardrails & Policy Framework](#10-guardrails--policy-framework)
11. [Context Engine Contract](#11-context-engine-contract)
12. [Compile-Time Workflow Validator](#12-compile-time-workflow-validator)
13. [Streaming & Real-Time UX](#13-streaming--real-time-ux)
14. [Cost Management](#14-cost-management)
15. [Error Handling & Failure Modes](#15-error-handling--failure-modes)
16. [Source of Truth](#16-source-of-truth)
17. [Scalability (0 → 10,000+)](#17-scalability-0--10000)
18. [Data Layer Additions](#18-data-layer-additions)
19. [Service Responsibility Matrix](#19-service-responsibility-matrix)
20. [End-to-End Worked Example](#20-end-to-end-worked-example)
21. [Implementation Roadmap](#21-implementation-roadmap)

---

## 1. Design Philosophy

### Non-Negotiable Principles

| # | Principle | What It Means |
|---|-----------|---------------|
| 1 | **Vertical-Agnostic** | The Workflow Engine has ZERO knowledge of "legal," "CA," or any domain. It sees graphs, nodes, edges, and policies. Verticals live in configuration data. |
| 2 | **Config-Driven** | Adding a new workflow = inserting a document in MongoDB. No code changes, no deploys. |
| 3 | **Tool-Agnostic** | Any tool registered in the `tools` collection can be a node. The engine doesn't care what the tool does. |
| 4 | **Context Engine as the Brain** | The Workflow Engine NEVER calls LLMs, embeddings, or MCP directly. Every "thinking" step goes through the Context Engine. The Context Engine does not require workflow-specific business logic, but it may accept workflow execution hints (`llm_tier`, `skip_memory`, structured `prior_context`). |
| 5 | **Additive Architecture** | Zero breaking changes to existing services. The Workflow Engine is a new, independent service that consumes existing APIs. |
| 6 | **Contracts Over Convention** | Every node returns a strict, typed result envelope. Every state layer is isolated. Every workflow version is immutable. No implicit behaviors. |
| 7 | **Observable** | Every node transition, every guardrail evaluation, every cost tick is logged. Full execution traces for debugging and analytics. |

### The Mental Model

```
TOOLS      = Atoms       (smallest unit of capability)
WORKFLOWS  = Molecules   (tools assembled into multi-step processes)
AGENTS     = Organisms   (workflows that run autonomously — FUTURE)

The Workflow Engine is the MOLECULE ASSEMBLER.
It doesn't know what atoms are made of.
It just knows how to combine them according to a blueprint.
```

The "blueprint" lives in MongoDB. The "atoms" live in the MCP Server (via Context Engine). The Workflow Engine merely reads the blueprint and orchestrates execution.

---

## 2. How It Fits into OmInsights

### Two Parallel User Paths

```
┌─────────────────────────────────────────────────────────────────────────┐
│                           ADMIN PORTAL UI                               │
│                                                                         │
│    ┌─────────────────────┐             ┌──────────────────────┐         │
│    │  Single-Tool Query  │             │  Workflow Picker     │         │
│    │  (existing path)    │             │  (new path)          │         │
│    └──────────┬──────────┘             └──────────┬───────────┘         │
│               │                                   │                     │
│               │  REST (existing)                  │  SSE stream (new)   │
└───────────────┼───────────────────────────────────┼─────────────────────┘
                │                                   │
                ▼                                   ▼
    ┌───────────────────┐            ┌─────────────────────────────┐
    │  Context Engine   │◄───────────│  Workflow Engine             │
    │  (port 8000)      │   REST     │  (LangGraph — port 8003)   │
    │                   │  per-node  │                              │
    │  Unchanged.       │            │  Reads workflows from Mongo │
    │  Processes each   │            │  Executes nodes via CE      │
    │  call as a normal │            │  Manages state, guardrails  │
    │  query.           │            │  Streams progress to UI     │
    └────────┬──────────┘            └─────────────────────────────┘
             │
             ▼
    ┌───────────────────┐
    │  MCP Server       │
    │  (port 8001)      │
    │  Unchanged.       │
    └───────────────────┘
```

**Path A (existing, unchanged):**
`UI → Context Engine → MCP Server → Response`

**Path B (new):**
`UI → Workflow Engine → [ Context Engine → MCP Server ] × N nodes → Final Response`

The Workflow Engine is purely additive. It calls the **exact same** `/query` endpoint on the Context Engine that the UI already calls.

---

## 3. Core Architecture

### LangGraph as the Runtime

We use **LangGraph** (by LangChain) as the stateful graph execution engine:

| LangGraph Feature | How We Use It |
|-------------------|---------------|
| **StateGraph** | Each workflow execution is a typed state graph |
| **Conditional edges** | Guardrails determine the next node (pass/fail/retry) |
| **Checkpointing** | State persists to MongoDB; allows resumption after failures or human pauses |
| **Interrupt-before** | Human-in-the-loop — pause a workflow for user review |
| **Streaming** | SSE node completion events streamed to the UI |
| **Cycles** | Retry loops, self-correcting workflows |
| **Subgraphs** | Composite workflows that call other workflows |

### LangGraph ≠ Workflow Definition

LangGraph is the **execution runtime**, not the definition format. The workflow definition lives in MongoDB as a portable JSON document. At execution time:

1. Reads the workflow definition from MongoDB (or compiled cache)
2. **Validates** the definition against compile-time rules (Section 12)
3. **Compiles** it into a LangGraph `StateGraph` dynamically
4. Caches the compiled graph (invalidate on workflow version change)
5. Executes the graph
6. Logs every transition

```
┌──────────────┐     ┌────────────────┐     ┌──────────────────┐     ┌───────────────┐
│  MongoDB     │     │  Compile-Time  │     │  Workflow Engine  │     │  LangGraph    │
│  "workflows" │────▶│  Validator     │────▶│  (compiler)      │────▶│  StateGraph   │
│  collection  │     │                │     │                  │     │  (runtime)    │
└──────────────┘     └────────────────┘     └──────────────────┘     └───────────────┘
      DATA             VALIDATION              COMPILER                 RUNTIME
```

### Compiled Workflow Cache

Once compiled, the LangGraph `StateGraph` is cached in-memory (TTL 5 min) and invalidated when the workflow version changes. This gives:
- Lower startup latency (no re-compilation per execution)
- Deterministic execution (same compiled graph for all runs of that version)
- Clear invalidation boundary (version change = cache miss = recompile)

---

## 4. Non-Negotiable Runtime Contracts

These contracts are the foundation of the platform. They are enforced in code, not just docs.

### 4.1 Strict Node Result Contract

**Every node — regardless of type — MUST return this exact envelope:**

```javascript
{
  // Was this node successful?
  "success": true,

  // The structured data output — typed per the node's output schema
  "data": {
    "obligations": [...],
    "parties": [...],
    "deadlines": [...]
  },

  // Human-readable summary for UI display and downstream context
  "summary": "Extracted 5 obligations, 3 parties, and 2 deadlines from the contract.",

  // Execution metadata
  "meta": {
    "node_id": "extract_obligations",
    "duration_ms": 2300,
    "tokens_used": 850,
    "cost_usd": 0.02,
    "model_used": "haiku",
    "retries": 0,
    "guardrail_passed": true
  },

  // If success=false
  "error": null                              // { "code": "GUARDRAIL_FAILED", "message": "..." }
}
```

**Why this is the highest-leverage decision:**

| Benefit | How It Helps |
|---------|--------------|
| **Deterministic edge transitions** | Condition nodes inspect `data.field`, not free text |
| **Easier debugging** | Every node result is structurally identical |
| **Easier replay** | Replay feeds the same envelope shape |
| **Safer retries** | Engine knows exactly what failed via `error.code` |
| **Easier UI rendering** | UI always knows where `summary`, `data`, `meta` live |
| **Easier analytics** | Uniform shape → uniform aggregation |
| **Easier evaluations** | Compare `data` across runs programmatically |
| **Future agent runtime** | Agents consume the same contract |

**Enforcement:** The Workflow Engine validates every node's raw output against this envelope before writing to state. If the Context Engine returns unstructured text, the engine wraps it into the envelope with `data: { "raw_text": "..." }`.

### 4.2 Workflow Versioning Rules

| Rule | Detail |
|------|--------|
| Every workflow version is **immutable** | Once version `1.0.0` is written, it is never mutated in-place |
| Edits create a **new version** | `1.0.0` → `1.1.0`. The old version remains for running/paused executions |
| Every execution is **pinned** to its starting version | If a workflow is edited while an execution is paused, the paused execution resumes with the version it started on |
| Checkpoints are **version-bound** | A checkpoint from version `1.0.0` cannot be resumed against version `1.1.0` |
| Only one version is **"live"** | The `workflows` collection has `is_live: true` on exactly one version per slug |
| Replay reproduces exact execution | Replay reads the pinned version, not the live version |

### 4.3 Checkpoint Compatibility Rules

- Checkpoints are valid only for the `workflow_id + version` they were created under
- If the workflow version changes, existing checkpoints for old versions remain valid for their version
- Checkpoints expire after 24 hours of inactivity (configurable per workflow)

### 4.4 Idempotency & Side-Effect Classification

Each node declares its **side-effect level**:

```javascript
"side_effects": "none"        // Pure data extraction/analysis — safe to retry freely
"side_effects": "read_only"   // Reads external data but writes nothing — safe to retry
"side_effects": "write"       // Sends email, updates record, calls external API — retry with caution
```

| Side-Effect Level | Retry Policy |
|-------------------|-------------|
| `none` | Retry freely. No risk. |
| `read_only` | Retry freely. May return different data on retry (eventual consistency). |
| `write` | Retry only with idempotency key. Engine generates `idempotency_key = hash(execution_id + node_id + attempt)` and passes it to the Context Engine. |

**For MVP:** All nodes are `none` or `read_only` (analysis tools). The `write` classification is the future-proofing for when workflows send emails or file documents.

### 4.5 Retry Semantics

| Rule | Detail |
|------|--------|
| Retries re-execute the **same node** with the **same inputs** | State does not roll back |
| Retry injects the failure reason as context | "Previous output was invalid because: missing 'overall_score'" |
| Max retries is per-node, defined in config | Default: 2 |
| Retry count is tracked in `system` state | Available for analytics |

---

## 5. Workflow-as-Data: MongoDB Schema

### Collection: `workflows`

```javascript
{
  "_id": "wf_contract_risk_analysis_v1.0.0",   // workflow_slug + version

  // Identity
  "name": "Contract Risk Analysis",
  "slug": "contract_risk_analysis",             // URL-safe, used in API paths
  "description": "Analyze a contract for risks, obligations, and key deadlines",
  "version": "1.0.0",                           // Semantic versioning
  "is_live": true,                              // Only one version per slug is live

  // Classification (vertical-AGNOSTIC — these are just tags)
  "tags": ["contracts", "risk", "analysis"],
  "category": "analysis",                       // analysis, generation, research, extraction
  "tier": "pro",                                // free, pro, enterprise

  // UI Metadata
  "icon": "shield-alert",
  "display_order": 1,
  "estimated_duration_s": 15,
  "is_featured": true,

  // ─────────────────────────────────────────────────────────
  //  THE GRAPH
  // ─────────────────────────────────────────────────────────

  "graph": {
    "input_schema": {
      "type": "object",
      "properties": {
        "document_id": { "type": "string", "description": "The document to analyze" },
        "focus_areas": { "type": "array", "items": {"type": "string"} }
      },
      "required": ["document_id"]
    },

    "output_schema": {
      "type": "object",
      "properties": {
        "risk_report": {"type": "string"},
        "risk_score": {"type": "number"},
        "obligations": {"type": "array"},
        "key_dates": {"type": "array"}
      }
    },

    "nodes": [
      {
        "id": "extract_obligations",
        "name": "Extract Obligations",
        "node_type": "tool",                     // tool | transform | condition | parallel | subworkflow
        "tool_slug": "obligation_extractor",
        "prompt_template": "Analyze the following contract and extract all obligations, parties involved, and any deadlines. Focus areas: {{focus_areas}}.",
        "input_mapping": {
          "document_text": "$.input.document_id",
          "focus_areas": "$.input.focus_areas"
        },
        "output_key": "obligations_result",
        "output_schema": {                       // Expected shape of data in result envelope
          "type": "object",
          "properties": {
            "obligations": {"type": "array"},
            "parties": {"type": "array"},
            "deadlines": {"type": "array"}
          },
          "required": ["obligations"]
        },
        "llm_tier": "fast",
        "side_effects": "none",
        "guardrail": {
          "type": "schema",
          "rule": { "required_fields": ["obligations"], "min_array_length": {"obligations": 1} },
          "on_fail": "retry",
          "max_retries": 2
        },
        "requires_approval": false
      },
      {
        "id": "classify_risks",
        "name": "Classify Risks",
        "node_type": "tool",
        "tool_slug": "risk_classifier",
        "prompt_template": "Given these contract obligations, classify each by risk level (low/medium/high/critical): {{obligations}}",
        "input_mapping": {
          "obligations": "$.working.obligations_result.data.obligations"
        },
        "output_key": "risk_classification",
        "output_schema": {
          "type": "object",
          "properties": {
            "classified_risks": {"type": "array"},
            "overall_score": {"type": "number"}
          },
          "required": ["classified_risks", "overall_score"]
        },
        "llm_tier": "fast",
        "side_effects": "none",
        "guardrail": {
          "type": "schema",
          "rule": { "required_fields": ["classified_risks", "overall_score"] },
          "on_fail": "retry",
          "max_retries": 1
        },
        "requires_approval": false
      },
      {
        "id": "generate_report",
        "name": "Generate Risk Report",
        "node_type": "tool",
        "tool_slug": "report_generator",
        "prompt_template": "Generate a professional contract risk analysis report. Obligations: {{obligations}}. Risk Classification: {{risks}}. Focus areas: {{focus_areas}}.",
        "input_mapping": {
          "obligations": "$.working.obligations_result.data",
          "risks": "$.working.risk_classification.data",
          "focus_areas": "$.input.focus_areas"
        },
        "output_key": "final_report",
        "output_schema": {
          "type": "object",
          "properties": {
            "report_text": {"type": "string"},
            "risk_score": {"type": "number"},
            "recommendations": {"type": "array"}
          },
          "required": ["report_text", "risk_score"]
        },
        "llm_tier": "premium",
        "side_effects": "none",
        "guardrail": {
          "type": "quality",
          "rule": { "min_length": 200, "must_contain_sections": ["Summary", "Risk Score", "Recommendations"] },
          "on_fail": "retry",
          "max_retries": 1
        },
        "requires_approval": true
      }
    ],

    "edges": [
      { "from": "START", "to": "extract_obligations" },
      { "from": "extract_obligations", "to": "classify_risks", "condition": null },
      { "from": "classify_risks", "to": "generate_report", "condition": null },
      { "from": "generate_report", "to": "END" }
    ]
  },

  // ── COST & LIMITS ────────────────────────────────────────
  "cost_policy": {
    "max_budget_usd": 0.25,
    "warn_at_usd": 0.15
  },

  // ── ANALYTICS (updated by system) ────────────────────────
  "analytics": {
    "total_runs": 0,
    "successful_runs": 0,
    "avg_duration_s": null,
    "avg_cost_usd": null,
    "avg_nodes_executed": null
  },

  // ── STATE ────────────────────────────────────────────────
  "enabled": true,
  "created_at": ISODate,
  "updated_at": ISODate,
  "created_by": "system"
}
```

---

## 6. Workflow Versioning & Execution Pinning

### The Problem

Without strict versioning:
- Paused workflow resumes after config changed → node names changed, edges changed, state shape changed → everything breaks silently.

### The Solution

```
┌───────────────────────────────────────────────────────────────┐
│                    VERSIONING LIFECYCLE                         │
├───────────────────────────────────────────────────────────────┤
│                                                                │
│  1. Author inserts workflow v1.0.0 (is_live: true)             │
│  2. User starts execution → pinned to v1.0.0                  │
│  3. Author edits workflow → creates v1.1.0 (is_live: true)    │
│     v1.0.0 becomes is_live: false (but still exists)          │
│  4. Existing paused execution STILL uses v1.0.0               │
│  5. New executions use v1.1.0                                  │
│  6. v1.0.0 auto-archived after all executions complete         │
│                                                                │
└───────────────────────────────────────────────────────────────┘
```

### In `workflow_executions`:

```javascript
{
  "workflow_slug": "contract_risk_analysis",
  "workflow_version": "1.0.0",                  // Pinned at start time
  "workflow_snapshot_id": "wf_contract_risk_analysis_v1.0.0"  // Exact document _id
}
```

### Replay

To replay an execution, the engine reads the **pinned version** (not the live version). This guarantees exact reproduction of the original execution path, given the same inputs.

---

## 7. The Execution Lifecycle

```
┌──────────────────────────────────────────────────────────────────────────┐
│                          EXECUTION LIFECYCLE                              │
├──────────────────────────────────────────────────────────────────────────┤
│                                                                          │
│  1. UI TRIGGER                                                           │
│     POST /workflows/{slug}/execute                                       │
│     Body: { "document_id": "doc_123", "focus_areas": ["liability"] }     │
│     → Returns: execution_id + SSE stream URL                             │
│                                                                          │
│  2. LOAD & VALIDATE                                                      │
│     Read live workflow version from MongoDB (or compiled cache)          │
│     Run compile-time validator (Section 12)                              │
│     If invalid → fail fast, return validation errors                    │
│     Pin execution to this workflow version                               │
│     Create execution record in `workflow_executions`                    │
│                                                                          │
│  3. FOR EACH NODE (via Node Adapter — Section 8):                        │
│     a. RESOLVE INPUTS                                                    │
│        Read input_mapping → pull from state layers ($.input, $.working)  │
│        Render prompt_template with resolved variables                    │
│                                                                          │
│     b. CHECK COST BUDGET                                                 │
│        If accumulated cost > max_budget_usd → graceful stop             │
│                                                                          │
│     c. EXECUTE via appropriate Node Adapter                              │
│        ToolNodeAdapter → calls Context Engine                            │
│        TransformNodeAdapter → reshapes data locally                     │
│        ConditionNodeAdapter → evaluates boolean expression              │
│                                                                          │
│     d. ENFORCE NODE RESULT CONTRACT                                      │
│        Validate raw response into standard envelope                     │
│        { success, data, summary, meta, error }                          │
│                                                                          │
│     e. EVALUATE GUARDRAIL                                                │
│        Validate envelope.data against node's guardrail rules            │
│        If fail → retry / skip / fail / fallback                         │
│                                                                          │
│     f. UPDATE STATE                                                      │
│        Store envelope at node.output_key in `working` state             │
│        Update `system` state (cost, duration, retries)                  │
│                                                                          │
│     g. STREAM PROGRESS                                                   │
│        SSE event to UI: { node_id, status, summary, duration, cost }    │
│                                                                          │
│     h. CHECK HUMAN APPROVAL                                              │
│        If requires_approval=true → checkpoint state, pause              │
│        Wait for PATCH /executions/{id}/approve                          │
│                                                                          │
│     i. RESOLVE NEXT EDGE                                                 │
│        Evaluate edge conditions → transition to next node               │
│                                                                          │
│  4. FINALIZE                                                             │
│     Compile final output from `working` state using output_schema        │
│     Move to `artifact` state for user-facing results                    │
│     Write execution record, close SSE                                    │
│                                                                          │
└──────────────────────────────────────────────────────────────────────────┘
```

---

## 8. Node Types & Node Adapters

### Why Node Adapters

The Workflow Engine core runtime should not contain type-specific execution logic. Instead, each node type has a dedicated **Node Adapter** that implements a common interface:

```python
class NodeAdapter(ABC):
    """Every node type implements this interface."""
    
    async def execute(self, node_config: dict, resolved_inputs: dict, context: ExecutionContext) -> NodeResult:
        """Execute the node and return a strict NodeResult envelope."""
        ...
    
    def validate_config(self, node_config: dict) -> list[ValidationError]:
        """Compile-time: validate this node's config is well-formed."""
        ...
```

This makes the engine extensible without polluting the core runtime. Adding a new node type = adding a new adapter class. Zero changes to the orchestrator.

### Node Types

| Node Type | `node_type` | Adapter | Calls CE? |
|-----------|-------------|---------|-----------|
| **Tool Node** | `"tool"` | `ToolNodeAdapter` | ✅ Yes |
| **Transform Node** | `"transform"` | `TransformNodeAdapter` | ❌ No |
| **Condition Node** | `"condition"` | `ConditionNodeAdapter` | ❌ No |
| **Parallel Node** | `"parallel"` | `ParallelNodeAdapter` | ✅ Yes (N calls) |
| **Subworkflow Node** | `"subworkflow"` | `SubworkflowNodeAdapter` | ✅ Via child WF |

Default is `"tool"` if omitted.

### Transform Node Example

```javascript
{
  "id": "format_output",
  "node_type": "transform",
  "name": "Format Final Output",
  "transform": {
    "risk_score": "{{ working.risk_classification.data.overall_score }}",
    "obligations": "{{ working.obligations_result.data.obligations }}",
    "report": "{{ working.final_report.data.report_text }}"
  },
  "output_key": "formatted_result"
}
```

### Condition Node Example (Branching)

```javascript
{
  "id": "check_risk_level",
  "node_type": "condition",
  "name": "Check Risk Level",
  "condition": {
    "field": "$.working.risk_classification.data.overall_score",
    "operator": "gte",
    "value": 7
  },
  "on_true": "escalate_to_review",
  "on_false": "generate_report"
}
```

---

## 9. State Management (Four-Layer Separation)

### Why Four Layers

Mixing model outputs, runtime metadata, user-visible results, and retry details into one object leads to migration pain at scale. We separate them from day one.

### The Four Layers

```javascript
{
  // ── LAYER 1: INPUT (Immutable) ──────────────────────────
  // What the user provided. Never modified during execution.
  "input": {
    "document_id": "doc_123",
    "focus_areas": ["liability", "termination"]
  },

  // ── LAYER 2: WORKING (Mutable, node-owned) ─────────────
  // Accumulated node result envelopes. Each node writes to its output_key.
  // This is the "scratchpad" of the workflow.
  "working": {
    "obligations_result": {
      "success": true,
      "data": { "obligations": [...], "parties": [...] },
      "summary": "Extracted 5 obligations and 3 parties.",
      "meta": { "duration_ms": 2300, "cost_usd": 0.02, "retries": 0 },
      "error": null
    },
    "risk_classification": { ... },
    "final_report": { ... }
  },

  // ── LAYER 3: SYSTEM (Mutable, engine-owned) ─────────────
  // Runtime metadata. Never shown to users. Used for orchestration.
  "system": {
    "execution_id": "wfx_abc123",
    "workflow_version": "1.0.0",
    "current_node": "classify_risks",
    "nodes_completed": ["extract_obligations"],
    "total_cost_usd": 0.02,
    "total_duration_ms": 2300,
    "total_tokens": 850,
    "retry_counts": { "extract_obligations": 0 },
    "guardrail_history": [
      { "node": "extract_obligations", "type": "schema", "passed": true }
    ]
  },

  // ── LAYER 4: ARTIFACT (Written at finalization) ─────────
  // Clean, user-facing output. Compiled from `working` using output_schema.
  // This is what the UI displays as the final result.
  "artifact": {
    "risk_report": "...",
    "risk_score": 7.5,
    "obligations": [...],
    "key_dates": [...]
  }
}
```

### Rules

| Layer | Who Writes | Who Reads | Mutable? |
|-------|-----------|-----------|----------|
| `input` | User (at trigger) | All nodes | ❌ Never |
| `working` | Node adapters | Other nodes (via input_mapping) | ✅ Append-only (nodes add, never overwrite others) |
| `system` | Engine runtime | Engine runtime only | ✅ Engine-managed |
| `artifact` | Engine (at finalization) | UI / API consumers | ❌ Written once |

### Persistence Strategy

| Phase | Store | Why |
|-------|-------|-----|
| **Active execution** | In-memory (LangGraph) | Speed |
| **Checkpoint** | MongoDB `workflow_checkpoints` | Resume after pauses/failures |
| **Completed** | MongoDB `workflow_executions` | Analytics and history |

---

## 10. Guardrails & Policy Framework

Guardrails are **quality control gates** between nodes. Fully config-driven.

### Guardrail Types

| Type | `guardrail.type` | What It Does |
|------|-------------------|--------------|
| **Schema** | `"schema"` | Validates `data` has required fields, correct types, minimum array lengths |
| **Quality** | `"quality"` | Checks `data` for minimum length, required sections |
| **LLM** | `"llm"` | Asks a fast LLM: "Does this output meet the requirement?" (scored 1-10) |
| **Custom** | `"custom"` | Evaluates a JSONPath boolean expression against `data` |
| **None** | `null` | No guardrail — always pass |

**Key:** Guardrails operate on the **`data`** field of the node result envelope (not raw text). This is why the strict result contract matters — it gives guardrails a stable surface to validate.

### On-Fail Policies

| Policy | Behavior |
|--------|----------|
| `retry` | Re-execute with failure context injected. Up to `max_retries`. |
| `skip` | Skip this node. `output_key` set to `{ success: false, data: null }`. |
| `fail` | Abort workflow. Return partial results with error. |
| `fallback` | Jump to `fallback_node` instead of normal next edge. |

---

## 11. Context Engine Contract

### Structured `prior_context` (Not Free Text)

The Workflow Engine passes context to the Context Engine in a structured format — not arbitrary text stuffing:

```javascript
POST /api/v1/query
{
  "user_id": "user_abc123",
  "session_id": "wf_exec_5f8a...",
  "query": "<rendered prompt>",
  "tools": ["obligation_extractor"],
  
  "options": {
    "llm_tier": "fast",
    "skip_memory": true,
    "skip_cache": false,
    
    // STRUCTURED prior_context — not free text
    "prior_context": {
      "workflow_name": "Contract Risk Analysis",
      "current_step": "2 of 3",
      "previous_results": [
        {
          "node": "extract_obligations",
          "summary": "Extracted 5 obligations, 3 parties, and 2 deadlines.",
          "key_data_points": ["Obligation A: payment by Dec 2026", "Party: Acme Corp"]
        }
      ]
    }
  }
}
```

### Why Structured

| Risk of free-text `prior_context` | Structured avoids it |
|-----------------------------------|---------------------|
| Prompt bloat (stuffing entire state) | Only summaries + key data points |
| Accidental context leakage | Explicit fields, nothing hidden |
| Non-deterministic prompt construction | Same structure every time |
| Token waste | Minimal, targeted context |

### What Changes in Context Engine

| Field | Change | Effort |
|-------|--------|--------|
| `llm_tier` | Route to different model | Small |
| `prior_context` (structured) | Inject formatted summary into prompt | Small |
| `skip_memory` | Don't persist this turn to user memory | Small |
| `skip_cache` | Bypass the cache tier | Already possible |

All backward-compatible. Existing direct-query calls work exactly as before.

---

## 12. Compile-Time Workflow Validator

### The Problem

At scale, the biggest pain will not be LangGraph issues. It will be **bad config in MongoDB.** A workflow author inserts a document with a typo in `node_id`, a dangling edge, or a missing `output_schema`, and the workflow fails at runtime for real users.

### The Solution

Every workflow definition is validated **before** it can be compiled or executed:

```
┌─────────────────────────────────────────────────────────────────┐
│                 COMPILE-TIME VALIDATION RULES                    │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  GRAPH INTEGRITY                                                 │
│  ✓ All edge targets reference existing node IDs                 │
│  ✓ Every node has at least one incoming edge (except START)     │
│  ✓ Every node has at least one outgoing edge (except END)       │
│  ✓ No orphan nodes (unreachable from START)                     │
│  ✓ At least one path from START to END exists                   │
│  ✓ Condition nodes have on_true and on_false targets            │
│                                                                  │
│  SCHEMA INTEGRITY                                                │
│  ✓ input_schema is valid JSON Schema                            │
│  ✓ output_schema is valid JSON Schema                           │
│  ✓ Every node's output_schema is valid JSON Schema              │
│  ✓ Every node's output_key is unique across the workflow        │
│                                                                  │
│  INPUT MAPPING INTEGRITY                                         │
│  ✓ All input_mapping JSONPaths resolve to existing keys          │
│  ✓ $.input.* paths match fields in graph.input_schema            │
│  ✓ $.working.* paths reference output_keys of upstream nodes     │
│  ✓ No node references output_keys of downstream/parallel nodes  │
│                                                                  │
│  TOOL INTEGRITY                                                  │
│  ✓ All tool_slug values exist in the `tools` collection         │
│  ✓ Tools are enabled                                             │
│  ✓ Tool tier matches or is below workflow tier                   │
│                                                                  │
│  GUARDRAIL INTEGRITY                                             │
│  ✓ Guardrail type is valid (schema/quality/llm/custom/null)     │
│  ✓ on_fail is valid (retry/skip/fail/fallback)                  │
│  ✓ fallback_node references an existing node ID                 │
│  ✓ max_retries is a positive integer                            │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

### When Validation Runs

1. **On workflow insert/update** — API validates before writing to MongoDB. Invalid workflows are rejected.
2. **On execution start** — Belt-and-suspenders check before compiling. Catches race conditions.
3. **On-demand** — Admin can validate a draft workflow before publishing.

### Validation Output

```javascript
{
  "valid": false,
  "errors": [
    { "type": "DANGLING_EDGE", "edge": {"from": "classify_risks", "to": "missing_node"}, "message": "Target node 'missing_node' does not exist" },
    { "type": "MISSING_TOOL", "node": "extract_obligations", "tool_slug": "obligation_extractor", "message": "Tool 'obligation_extractor' not found in tools collection" }
  ],
  "warnings": [
    { "type": "NO_GUARDRAIL", "node": "format_output", "message": "Node has no guardrail. Output will not be validated." }
  ]
}
```

---

## 13. Streaming & Real-Time UX

### SSE Protocol

On workflow start, the UI opens an SSE connection:

```
GET /workflows/executions/{execution_id}/stream
Accept: text/event-stream
```

Events follow the node result contract — the `summary` field provides human-readable updates:

```
event: node_start
data: {"node_id": "extract_obligations", "node_name": "Extract Obligations", "step": 1, "total_steps": 3}

event: node_complete
data: {"node_id": "extract_obligations", "success": true, "summary": "Extracted 5 obligations and 3 parties.", "duration_ms": 2300, "cost_usd": 0.02}

event: guardrail_fail
data: {"node_id": "classify_risks", "guardrail_type": "schema", "reason": "missing 'overall_score'", "action": "retry", "attempt": 2}

event: node_complete
data: {"node_id": "classify_risks", "success": true, "summary": "Classified 5 risks. Overall score: 7.5/10.", "duration_ms": 3100, "cost_usd": 0.03}

event: approval_required
data: {"node_id": "generate_report", "message": "Review the draft risk report.", "preview": "...summary..."}

event: workflow_complete
data: {"status": "success", "total_duration_ms": 12400, "total_cost_usd": 0.10, "artifact": {...}}
```

### SSE Reconnection

If the client disconnects (page refresh, network drop):
- Reconnect using `Last-Event-ID` header
- Engine replays missed events from execution log
- If at `approval_required` step: show approval dialog immediately

---

## 14. Cost Management

### Tiered LLM Per Node

| Task Nature | `llm_tier` | Model | Relative Cost |
|-------------|------------|-------|---------------|
| Extraction, classification | `"fast"` | Haiku / small | 1x |
| Retrieval, search | `"default"` | Sonnet / medium | 5x |
| Synthesis, generation | `"premium"` | Sonnet / large | 10x |

A 4-node workflow with smart tiering costs ~2x a single premium call, not 4x.

### Budget Guards

If budget is exceeded mid-workflow:
1. Current node completes (no mid-call abort)
2. Remaining nodes are skipped
3. Partial results returned with `"status": "budget_exceeded"`
4. `artifact` contains whatever was produced up to that point

---

## 15. Error Handling & Failure Modes

### Standard Error Categories

| Error Type | Source | Handling |
|------------|--------|----------|
| **CE timeout** | Network / CE overload | Retry × 2 with backoff |
| **CE 5xx** | CE crash | Retry × 1, then abort |
| **Guardrail failure** | Bad output quality | Follow `on_fail` policy |
| **Budget exceeded** | Cost overrun | Graceful stop, partial results |
| **Human timeout** | User doesn't approve | Checkpoint, expire after 24h |
| **Invalid workflow** | Bad config in MongoDB | Fail fast at compile time |

### Architecture-Level Failure Modes

These are the subtle, production-breaking scenarios:

| Failure Mode | What Happens | How We Handle It |
|--------------|--------------|-----------------|
| **Workflow config changed while paused** | Author edits v1.0.0 while user has paused execution | Execution is pinned to v1.0.0. Edits create v1.1.0. Paused execution resumes on v1.0.0. No conflict. |
| **CE returns schema-incompatible output** | Context Engine returns free text instead of structured JSON | Engine wraps it: `{ success: true, data: { raw_text: "..." } }`. Guardrail decides if that's acceptable. |
| **MCP tool removed but workflow references it** | Admin disables/removes a tool | Compile-time validator catches this on next execution attempt. Workflow marked unhealthy. Admin notified. |
| **Same execution resumed twice** | Two WE instances try to resume same checkpoint | MongoDB: use `findOneAndUpdate` with `status: "paused"` filter. Only one wins. Other gets 409 Conflict. |
| **SSE disconnects during long workflow** | Client drops connection | Workflow continues running server-side. Client reconnects and replays missed events from execution log. |
| **User refreshes page at approval step** | Browser state lost | Execution state is in MongoDB. On page load, UI calls `GET /executions/{id}` → sees `status: "awaiting_approval"` → shows approval dialog. |
| **CE cache returns stale subquery result** | CE caches an intermediate answer that's no longer valid | Workflow-initiated queries use `skip_cache: true` for nodes that depend on fresh document data. Cache-safe nodes can opt in. |

---

## 16. Source of Truth

Explicit ownership of each data concern:

| Concern | Source of Truth | Collection / Store |
|---------|----------------|-------------------|
| **Workflow definition** | `workflows` collection | MongoDB |
| **Active/paused execution state** | `workflow_checkpoints` collection | MongoDB |
| **Completed execution history** | `workflow_executions` collection | MongoDB |
| **Tool definitions** | `tools` collection | MongoDB |
| **User long-term memory** | Context Engine's `user_memory` | MongoDB |
| **User session memory** | Context Engine's Redis | Redis |
| **Tool execution logs** | MCP Server's `tool_executions` | MongoDB |
| **User accounts & auth** | Business Service's `users` | MongoDB |

The Workflow Engine **owns** `workflows`, `workflow_executions`, and `workflow_checkpoints`. It **reads** from `tools` (to validate tool references) and **delegates** to Context Engine for everything intelligence-related.

---

## 17. Scalability (0 → 10,000+)

| Scale | Bottleneck | Solution |
|-------|------------|----------|
| **0–100** | None — single instance | Focus on getting 5 workflows solid |
| **100–1,000** | Concurrent executions | WE is stateless (state in MongoDB). Scale horizontally. |
| **1,000–5,000** | CE throughput, LLM costs | Tiered LLM + CE cache + parallel nodes |
| **5,000–10,000** | Queue pressure on CE | SQS between WE and CE. Async node execution. |
| **10,000+** | Multi-region | MongoDB Atlas replication. Per-region WE instances. |

### Stateless by Design

The Workflow Engine holds no in-process state between requests. All state lives in MongoDB. This means:
- Any WE instance can resume any workflow
- Horizontal scaling is trivial
- Crash recovery is automatic (rebuild from checkpoint)

---

## 18. Data Layer Additions

### New Collections

| Collection | Owner | Purpose |
|------------|-------|---------|
| `workflows` | Workflow Engine | Workflow definitions (versioned, immutable) |
| `workflow_executions` | Workflow Engine | Execution logs + results + traces |
| `workflow_checkpoints` | Workflow Engine | LangGraph state checkpoints |

### Collection: `workflow_executions` (Updated)

```javascript
{
  "_id": "wfx_abc123",
  "workflow_slug": "contract_risk_analysis",
  "workflow_version": "1.0.0",               // Pinned
  "workflow_snapshot_id": "wf_contract_risk_analysis_v1.0.0",
  "user_id": "user_abc123",

  // Four-layer state snapshot at completion
  "input": { "document_id": "doc_123", "focus_areas": ["liability"] },
  "artifact": { "risk_report": "...", "risk_score": 7.5 },

  // Execution trace (per-node, from system state)
  "nodes_executed": [
    {
      "node_id": "extract_obligations",
      "status": "success",
      "summary": "Extracted 5 obligations and 3 parties.",
      "started_at": ISODate,
      "completed_at": ISODate,
      "duration_ms": 2300,
      "cost_usd": 0.02,
      "tokens_used": 850,
      "retries": 0,
      "guardrail_passed": true
    }
  ],

  "status": "completed",
  "error": null,
  "total_cost_usd": 0.10,
  "total_duration_ms": 12400,
  "total_tokens": 3570,
  "started_at": ISODate,
  "completed_at": ISODate
}
```

---

## 19. Service Responsibility Matrix

```
┌──────────────────────────────────────────────────────────────────────┐
│                    UPDATED: SERVICE RESPONSIBILITY MATRIX              │
├──────────────────────────────────────────────────────────────────────┤
│                                                                       │
│  WORKFLOW ENGINE (NEW — port 8003)                                    │
│  ├─ DOES: Load + validate + compile workflow definitions              │
│  ├─ DOES: Execute nodes via Node Adapters                             │
│  ├─ DOES: Enforce strict node result contracts                        │
│  ├─ DOES: Manage four-layer state (input/working/system/artifact)    │
│  ├─ DOES: Evaluate guardrails between nodes                          │
│  ├─ DOES: Stream progress to UI (SSE)                                │
│  ├─ DOES: Track cost, enforce budget guards                          │
│  ├─ DOES: Support human-in-the-loop pauses                           │
│  ├─ DOES: Pin executions to immutable workflow versions               │
│  ├─ DOES: Log full execution traces                                   │
│  │                                                                    │
│  ├─ DOES NOT: Call LLMs directly                                     │
│  ├─ DOES NOT: Call MCP Server directly                               │
│  ├─ DOES NOT: Handle user authentication                             │
│  ├─ DOES NOT: Know about verticals / domains                         │
│  └─ DOES NOT: Define tools                                           │
│                                                                       │
│  CONTEXT ENGINE (port 8000 — minimal additions)                      │
│  ├─ DOES: Process queries (unchanged)                                │
│  ├─ NEW: Accept optional `llm_tier` hint                             │
│  ├─ NEW: Accept structured `prior_context` object                    │
│  ├─ NEW: Accept `skip_memory` flag                                   │
│  └─ OTHERWISE: Completely unchanged                                   │
│                                                                       │
│  MCP SERVER (port 8001) — Completely unchanged                       │
│  BUSINESS SERVICE (port 8005) — Adds workflow catalog read API       │
│                                                                       │
│  ADMIN PORTAL UI (ENHANCEMENTS)                                      │
│  ├─ NEW: Workflow picker component                                   │
│  ├─ NEW: Live execution progress view (SSE)                          │
│  ├─ NEW: Human approval dialog                                       │
│  └─ NEW: Workflow history view                                        │
│                                                                       │
└──────────────────────────────────────────────────────────────────────┘
```

---

## 20. End-to-End Worked Example

**Workflow:** Contract Risk Analysis  
**User:** Priya Sharma (user_abc123)  
**Document:** partnership_agreement_v3.pdf (doc_456)

### Step-by-Step Run Trace

```
─── TRIGGER ────────────────────────────────────────────────────────────
» UI:  POST /workflows/contract_risk_analysis/execute
       Body: { "document_id": "doc_456", "focus_areas": ["liability"] }
« API: { "execution_id": "wfx_789", "stream": "/executions/wfx_789/stream" }

─── LOAD & VALIDATE ────────────────────────────────────────────────────
Engine: Load workflow "contract_risk_analysis" v1.0.0 from MongoDB
Engine: Run compile-time validator → ✅ All checks passed
Engine: Pin execution wfx_789 to v1.0.0
Engine: Initialize state:
  input:   { document_id: "doc_456", focus_areas: ["liability"] }
  working: {}
  system:  { execution_id: "wfx_789", workflow_version: "1.0.0", current_node: null }
  artifact: null

─── NODE 1: extract_obligations ────────────────────────────────────────
Engine: Resolve inputs from state:
  document_text → $.input.document_id → "doc_456"
  focus_areas   → $.input.focus_areas  → ["liability"]

Engine: Render prompt:
  "Analyze the following contract and extract all obligations..."

Engine: Check budget → $0.00 / $0.25 → OK

Engine: ToolNodeAdapter → POST Context Engine /api/v1/query
  {
    user_id: "user_abc123",
    session_id: "wf_exec_wfx_789",
    query: "<rendered prompt>",
    tools: ["obligation_extractor"],
    options: {
      llm_tier: "fast",
      skip_memory: true,
      prior_context: { workflow_name: "Contract Risk Analysis", current_step: "1 of 3", previous_results: [] }
    }
  }

CE Response: { obligations: [{...}, {...}, {...}], parties: ["Acme", "Beta"], deadlines: ["2026-12-01"] }

Engine: Wrap into NodeResult envelope:
  {
    success: true,
    data: { obligations: [3 items], parties: [2 items], deadlines: [1 item] },
    summary: "Extracted 3 obligations, 2 parties, and 1 deadline.",
    meta: { node_id: "extract_obligations", duration_ms: 2300, cost_usd: 0.02, retries: 0 },
    error: null
  }

Engine: Evaluate guardrail (schema) → required_fields: ["obligations"] → ✅ PASSED
Engine: Write envelope to working.obligations_result
Engine: Update system: cost=$0.02, current_node=null, nodes_completed=["extract_obligations"]
Engine: SSE → event: node_complete { summary: "Extracted 3 obligations, 2 parties, and 1 deadline." }

─── NODE 2: classify_risks ─────────────────────────────────────────────
Engine: Resolve inputs:
  obligations → $.working.obligations_result.data.obligations → [3 items]

Engine: ToolNodeAdapter → POST Context Engine
Engine: CE Response: { classified_risks: [...], overall_score: 7.5 }

Engine: Evaluate guardrail (schema) → ❌ FAILED (attempt 1)
  Reason: overall_score was returned as string "7.5", not number

Engine: Retry with context:
  "Previous output was invalid. 'overall_score' must be a number, got string."

Engine: CE Response (retry): { classified_risks: [...], overall_score: 7.5 }
Engine: Evaluate guardrail → ✅ PASSED (attempt 2)
Engine: Write to working.risk_classification
Engine: SSE → event: node_complete { summary: "Classified 3 risks. Overall score: 7.5/10." }

─── NODE 3: generate_report ────────────────────────────────────────────
Engine: Check requires_approval=true → will pause AFTER execution

Engine: Resolve inputs:
  obligations → $.working.obligations_result.data
  risks       → $.working.risk_classification.data
  focus_areas → $.input.focus_areas

Engine: ToolNodeAdapter → POST Context Engine (llm_tier: "premium")
Engine: CE Response: { report_text: "## Summary\n...", risk_score: 7.5, recommendations: [...] }
Engine: Evaluate guardrail (quality) → ✅ PASSED

Engine: SSE → event: approval_required { preview: "## Summary\nThis contract..." }
Engine: Checkpoint state to MongoDB workflow_checkpoints
Engine: PAUSE — waiting for user approval

... 3 minutes later ...

» UI:  PATCH /executions/wfx_789/approve   { "approved": true }

Engine: Resume from checkpoint
Engine: Write to working.final_report

─── FINALIZE ───────────────────────────────────────────────────────────
Engine: Compile artifact from working using output_schema:
  artifact: {
    risk_report: "## Summary\nThis contract...",
    risk_score: 7.5,
    obligations: [3 items],
    key_dates: ["2026-12-01"]
  }

Engine: Write workflow_executions record:
  status: "completed"
  total_cost_usd: 0.10
  total_duration_ms: 12400 (excluding approval wait)
  total_tokens: 3570

Engine: SSE → event: workflow_complete { artifact: {...} }
```

---

## 21. Implementation Roadmap

### Phase 0: Prerequisite (Current)

- [ ] Context Engine `/query` endpoint stable and tested
- [ ] MCP Server tool execution reliable
- [ ] At least 3 tools working end-to-end

### Phase 1: Foundation + Contracts (Week 1-2)

- [ ] Create `om-insights-workflow-engine/` repository
- [ ] FastAPI service scaffold (port 8003)
- [ ] Define `NodeResult` envelope as a strict Pydantic model
- [ ] Define four-layer state model (`input/working/system/artifact`)
- [ ] MongoDB `workflows` collection with schema validation + versioning
- [ ] Compile-time workflow validator (graph integrity, schema integrity, tool integrity)
- [ ] Generic LangGraph compiler: reads workflow JSON → validates → builds StateGraph
- [ ] `ToolNodeAdapter` → calls Context Engine, wraps response into `NodeResult`
- [ ] MongoDB checkpointing for state persistence
- [ ] 1 test workflow: "Contract Risk Analysis"
- [ ] Add to `start_all.sh`

### Phase 2: Guardrails & Streaming (Week 3-4)

- [ ] Implement guardrail types: schema, quality, llm, custom
- [ ] On-fail policies: retry (with context injection), skip, fail, fallback
- [ ] SSE streaming endpoint with reconnection support
- [ ] Cost tracking per node + budget guards
- [ ] Compiled workflow cache (in-memory, version-keyed)
- [ ] Human-in-the-loop pause + resume API

### Phase 3: UI Integration (Week 5-6)

- [ ] Workflow catalog API on Business Service (read from `workflows`)
- [ ] Workflow picker component in OmInsights UI
- [ ] Live execution progress view (SSE consumer)
- [ ] Human approval dialog
- [ ] Workflow history view

### Phase 4: Advanced Node Types (Week 7-8)

- [ ] `TransformNodeAdapter` (data reshaping, no LLM)
- [ ] `ConditionNodeAdapter` (branching)
- [ ] `ParallelNodeAdapter` (fan-out/fan-in)
- [ ] `SubworkflowNodeAdapter` (composition)

### Phase 5: Production Hardening (Week 9-10)

- [ ] Idempotency keys for `write` side-effect nodes
- [ ] Rate limiting per user
- [ ] Async queue between WE and CE (for scale)
- [ ] Execution replay (for debugging)
- [ ] Context Engine: `llm_tier`, structured `prior_context`, `skip_memory` options

---

*Document Status: v2.0.0 — DRAFT FOR REVIEW*  
*Last Updated: March 2026*
