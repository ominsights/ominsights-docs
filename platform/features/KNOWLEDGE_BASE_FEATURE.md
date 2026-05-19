# Knowledge Bases — Feature Documentation

> **Version:** 2.1.0
> **Last Updated:** April 2026
> **Status:** LIVE — Two-pass architecture, user-selected injection, execution warnings on degradation
> **Audience:** Engineers, AI agents, maintainers

---

## 1 · What It Is

Knowledge Bases (KB) let business owners create reusable reference material — templates, style guides, instructions, preferences, checklists, terminology — that shapes AI outputs when selected.

Unlike regular documents (which are *searched* via tools), KB entries are *applied*: they format and constrain AI responses using a two-pass architecture.

**Key design principle:** KB entries are opt-in per query. Users select which entries to apply in Ask AI. No auto-injection — the user controls what shapes their response.

This works for any vertical. The system is vertical-agnostic by design.

---

## 2 · User Flows

### Flow 1: Create a KB Entry

```
Owner → My Business → Knowledge Base tab → "Add New Entry"
  → Enter title
  → Select type (Template, Policy, Style Guide, Checklist, etc.)
  → Paste content (markdown supported)
  → Optional: description, auto-apply toggle
  → Save → Entry is active immediately
```

### Flow 2: Use KB in Ask AI (User-Selected)

```
User → Ask AI
  → Type query in chat input
  → Click 📚 (Knowledge Base button) next to document/tool buttons
  → Picker shows active KB entries as checkable chips
  → Select one or more entries (purple chips appear below input)
  → Send query
  → Context Engine:
      Pass 1: Analyze document / generate response (ambient KB only)
      Pass 2: Reformat using selected templates (if templates selected)
  → User gets response shaped by their KB selections
```

### Flow 3: Manage KB Entries

```
Owner → Knowledge Base tab
  → List view with search
  → Edit entry (title, content, type)
  → Toggle active/inactive
  → Delete entry
```

---

## 3 · Two-Pass Architecture

The core innovation. When users select KB templates, the system uses two LLM passes:

```
Pass 1 (Main LLM Phase):
  ┌─────────────────────────────────────────────────────┐
  │ System Prompt:                                       │
  │   Layers 1-4: Identity, persona, domain, business   │
  │   Layer 4.5: AMBIENT KB ONLY                        │
  │     (policies, style guides, terminology)             │
  │   Layers 5-7: Rules, mode, tool frame               │
  │                                                      │
  │ + Chat history + Tool results + User query           │
  │                                                      │
  │ → LLM focuses on understanding the document          │
  │ → Extracts facts, names, dates, amounts              │
  │ → Generates comprehensive analysis                   │
  └─────────────────────────────────────────────────────┘
                          │
                          ▼
Pass 2 (KB Refinement — conditional):
  ┌─────────────────────────────────────────────────────┐
  │ System Prompt:                                       │
  │   "You are a document formatter. Reformat this       │
  │    content to match the template. Preserve ALL       │
  │    facts."                                           │
  │                                                      │
  │ + KB template content                                │
  │ + Pass 1 output (the raw analysis)                   │
  │                                                      │
  │ → LLM focuses entirely on formatting                 │
  │ → Restructures content to match template exactly     │
  │ → Fills template fields with real data               │
  └─────────────────────────────────────────────────────┘
```

**Why two passes:**
- Pass 1 focuses on WHAT (document understanding) — no template distraction
- Pass 2 focuses on HOW (formatting) — template gets 100% attention
- Single-pass tries both simultaneously → generic output that vaguely follows the template
- Two-pass produces exact template adherence with real data

**When Pass 2 runs:**
- User selected KB entries that include templates, exemplars, or checklists
- Pass 1 response is substantial (≥ 100 chars, not an error)

**When Pass 2 does NOT run:**
- No KB entries selected → pure BAU flow
- Only ambient KB selected (policies, style guides) → ambient goes in Pass 1, no Pass 2
- Pass 1 failed or returned an error → no point reformatting an error

**Failure mode:** If Pass 2 times out or fails, Pass 1 response is returned as-is. User gets a good answer without template formatting rather than no answer.

---

## 4 · KB Entry Types

| Type | Enum Value | Pass 1 (Ambient) | Pass 2 (Refinement) | Purpose |
|------|-----------|-------------------|---------------------|---------|
| Policy | `policy` | ✅ Injected | — | Hard constraints ("never provide direct advice") |
| Style Guide | `style_guide` | ✅ Injected | — | Tone, voice, formatting rules |
| Terminology | `terminology` | ✅ Injected | — | Glossary, preferred terms |
| Template | `template_schema` | — | ✅ Used for reformatting | Document structure to follow |
| Checklist | `checklist` | — | ✅ Used for reformatting | Review criteria, compliance items |
| Exemplar | `exemplar` | — | ✅ Used for reformatting | Gold-standard output examples |
| Boilerplate | `boilerplate` | — | ✅ Used for reformatting | Standard clauses, disclaimers |

**Ambient entries** shape the LLM's behavior in Pass 1 (tone, constraints, terminology).
**Selective entries** drive the reformatting in Pass 2 (templates, checklists, exemplars).

---

## 5 · Request/Response Flow

```
Frontend (Ask AI)
  │
  ├─ User selects KB entries via 📚 picker
  ├─ Selected IDs: ["kb_abc", "kb_def"]
  │
  └─ POST /v1/query  (Business Service proxy signs the CE request server-side)
       {
         query: "Draft this case nicely",
         active_tools: ["draft_generator"],
         filters: { document_id: "doc_123" },
         metadata: { kb_entry_ids: ["kb_abc", "kb_def"] }
       }
            │
            ▼
Context Engine
  │
  ├─ Phase 0: Cache check (Tier 1 exact match)
  │
  ├─ Phase 1: Pre-LLM
  │   ├─ Parallel load:
  │   │   ├─ Session memory (Redis)
  │   │   ├─ Session checkpoints (MongoDB)
  │   │   └─ KB entries (Business Service HTTP) ← only if kb_entry_ids present
  │   │       └─ POST /v1/business/{biz}/knowledge-base/resolve
  │   │           { entry_ids: ["kb_abc","kb_def"], token_budget: 2000 }
  │   │       └─ Returns ALL selected entries (ambient + selective)
  │   │
  │   ├─ Map KB entries → ResolvedKBContext (typed buckets)
  │   │   ├─ Ambient: policies, style_guides, terminology → Pass 1 prompt
  │   │   └─ Selective: templates, exemplars, checklists → held for Pass 2
  │   ├─ Execute MCP tools (document analysis)
  │   └─ Build prompt (ONLY ambient KB in Layer 4.5, templates excluded)
  │
  ├─ Phase 2: LLM (Pass 1 — document analysis)
  │   └─ Prompt contains: system layers + ambient KB + tool results + history
  │   └─ Templates are NOT in this prompt — LLM focuses on document understanding
  │
  ├─ Phase 2.5: KB Refinement (Pass 2 — conditional)
  │   └─ Only if templates/exemplars/checklists were in the selected KB entries
  │   └─ Input: Pass 1 response + template content from ResolvedKBContext
  │   └─ Output: Same facts, restructured to match the template exactly
  │
  ├─ Phase 3: Post-LLM (background)
  │   ├─ Persist session memory
  │   └─ Track KB usage (fire-and-forget)
  │
  └─ Return response + execution_warnings
       (warnings include KB_LOAD_FAILED, KB_REFINEMENT_TIMEOUT, etc. if any degradation occurred)
```

---

## 6 · Service Responsibilities

### Business Service (Port 8005) — KB CRUD Owner

| Component | File | Purpose |
|-----------|------|---------|
| Repository | `repositories/knowledge_base_repository.py` | MongoDB CRUD, resolution query |
| Service | `services/knowledge_base_service.py` | Business logic, validation, toggle, resolve |
| Model | `models/knowledge_base.py` | `KBEntryType`, `KBEntryStatus`, `KBScope` |
| User routes | `api/v1/user/knowledge_base/` | User CRUD, stats, and style extraction |
| Internal routes | `api/v1/internal/knowledge_base_routes.py` | Internal resolve/track-usage callbacks |

**API Endpoints:**

| Method | Path | Purpose |
|--------|------|---------|
| `POST` | `/v1/businesses/me/knowledge-base` | Create entry |
| `GET` | `/v1/businesses/me/knowledge-base` | List entries |
| `GET` | `/v1/businesses/me/knowledge-base/{id}` | Get single entry |
| `PUT` | `/v1/businesses/me/knowledge-base/{id}` | Update entry |
| `DELETE` | `/v1/businesses/me/knowledge-base/{id}` | Delete entry |
| `POST` | `/v1/businesses/me/knowledge-base/{id}/toggle` | Toggle active |
| `POST` | `/v1/business/{biz}/knowledge-base/resolve` | Resolve (internal) |
| `POST` | `/v1/business/{biz}/knowledge-base/track-usage` | Track usage (internal) |

### Context Engine (Port 8000) — KB Consumer

| Component | File | Purpose |
|-----------|------|---------|
| Loader | `adapters/business_service/knowledge_base_client.py` plus `pipeline/steps/pre_llm/knowledge_base_loading.py` | HTTP client to /resolve, composed only by recipes that need KB |
| Mapper | `fusion/assembly/kb_resolution_mapper.py` | Raw dicts -> ResolvedKBContext |
| Assembler | `fusion/assembly/mcp_context_assembler.py` | Attaches kb_context to MCPContext |
| Message Builder | `fusion/prompt/message_builder.py` | Ambient-only KB in Pass 1 prompt |
| Composer | `fusion/prompt/prompt_composer.py` | Layer 4.5 rendering |
| Budget | `fusion/optimization/smart_context_manager.py` | KB token budget (40% cap) |
| **Refinement** | `pipeline/executors/kb_refinement/default_kb_refinement_executor.py` | **Pass 2 reformatting** |
| **Style Extractor** | `pipeline/executors/kb_refinement/style_extractor.py` | **L2: extract style from exemplars** |
| Tracking | `pipeline/executors/post_llm/kb_usage.py` through PostLLM executor | Usage tracking |

### Frontend (Port 4200)

| Component | File | Purpose |
|-----------|------|---------|
| KB Service | `core/services/knowledge-base.service.ts` | API client |
| KB Model | `core/models/knowledge-base.model.ts` | TypeScript interfaces |
| KB Management | `workspace-knowledge.component.ts` | CRUD UI |
| KB Picker | `owner-chat.component.ts` + `.html` | 📚 picker in Ask AI |
| Query Service | `core/services/query.service.ts` | Passes kb_entry_ids in metadata |

---

## 7 · Data Model

**Collection:** `knowledge_base_entries` in `business-service` database

Key fields:
- `entry_id`, `business_id`, `entry_type`, `title`, `content_inline`
- `status` ("active" | "archived" | "draft"), `is_active` (boolean)
- `token_count` (pre-computed), `priority` (0-100)
- `scope` ("business" | "domain" | "project" | "document")
- `usage_count`, `last_used_at`

---

## 8 · Typed Contract: ResolvedKBContext

Defined in `shared_layer/model/kb_contracts.py`:

```python
class ResolvedKBContext(BaseModel):
    policies: List[Dict]       # → Pass 1 (ambient)
    style_guides: List[Dict]   # → Pass 1 (ambient)
    terminologies: List[Dict]  # → Pass 1 (ambient)
    templates: List[Dict]      # → Pass 2 (refinement)
    checklists: List[Dict]     # → Pass 2 (refinement)
    exemplars: List[Dict]      # → Pass 2 (refinement)
    trace: List[KBAppliedTrace]
    total_token_cost: int
```

---

## 9 · Configuration

```yaml
# context_engine_config.yaml
kb:
  enabled: true
  business_service_url: "http://localhost:8005"
  resolve_timeout: 2.0
  default_token_budget: 2000
  max_entries_per_request: 8
```

---

## 10 · Failure Modes

| Failure | Impact | Mitigation | Warning Code |
|---------|--------|------------|--------------|
| Business Service /resolve times out | No KB in prompt | 2s timeout, 3 retries. BAU flow continues. | `KB_LOAD_FAILED` |
| Pass 2 refinement times out | No template formatting | Returns Pass 1 response as-is. | `KB_REFINEMENT_TIMEOUT` |
| Pass 2 refinement fails | No template formatting | Returns Pass 1 response as-is. | `KB_REFINEMENT_FAILED` |
| No KB entries selected | Zero KB overhead | Guard skips all KB code. Pure BAU. | — |
| KB tokens exceed 40% budget | Capped | SmartContextManager hard-caps. | `CONTEXT_BUDGET_EXCEEDED` |
| MongoDB connection timeout | No KB loaded | Graceful degradation — empty list. | `KB_LOAD_FAILED` |

All failure modes emit execution warnings in the response so the caller knows what degraded. See `../../om-insights-context-engine/CONTEXT_ENGINE_ARCHITECTURE.md` → Execution Warnings for the full warning code reference.

---

## 11 · Level 2: Style Extraction (Architecture Ready)

**File:** `pipeline/executors/kb_refinement/style_extractor.py`

Instead of manually writing style guides, users will upload a document they're proud of. The system analyzes it and extracts reusable style rules:

```
User uploads exemplar → StyleExtractor.extract()
  → LLM analyzes: structure, tone, terminology, formatting, density
  → Returns: auto-generated KB entries (style_guide type)
  → Stored as KB entries with source_document reference
  → Future drafts automatically follow the extracted style
```

**Live.** The `StyleExtractor` class is wired end-to-end: CE endpoint (`POST /v1/context-engine/extract-style`), BS proxy (`POST /v1/businesses/me/knowledge-base/extract-style`), and frontend UI ("Extract Style from Document" panel in KB management). Users paste document text, the system extracts style rules, and results are saved as KB entries. Automatic extraction on document upload is a future enhancement (BL-053).

---

## 12 · Guard Mechanism

The critical safety design: KB is opt-in, never auto-injected.

```
if metadata.kb_entry_ids is present and non-empty:
    → Load KB entries from Business Service
    → Map to ResolvedKBContext
    → Ambient entries → Pass 1 prompt
    → Templates/exemplars → Pass 2 refinement
else:
    → Skip ALL KB code
    → Zero HTTP calls, zero tokens, zero latency
    → Pure BAU flow (identical to pre-KB behavior)
```

---

*For Context Engine internals, see `../../om-insights-context-engine/CONTEXT_ENGINE_ARCHITECTURE.md`.*
*For platform architecture, see `../OMINSIGHTS_PLATFORM_ARCHITECTURE.md`.*
