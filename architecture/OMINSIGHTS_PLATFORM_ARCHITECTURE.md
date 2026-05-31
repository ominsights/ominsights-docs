# OmInsights — Platform Architecture & Product Overview

> **Audience:** Product owners, leadership, design partners, and new team members  
> **Purpose:** A single source of truth for what OmInsights is, how it works, and where it's going  
> **Last Updated:** April 26, 2026

---

## 1. What Is OmInsights?

OmInsights is an **AI-powered document intelligence platform** that helps professionals — lawyers, chartered accountants, consultants — get instant, accurate answers from their own business documents using natural language.

A user uploads their files (contracts, case files, financial reports), and OmInsights processes, indexes, and makes them searchable through a conversational AI interface. The AI doesn't just search — it analyzes, drafts, compares, and researches using domain-specific tools that the user can select or let the system choose automatically.

**The core value proposition:** Instead of manually reading through hundreds of pages to find a clause, compare contracts, or draft a legal notice, a professional can ask a question in plain language and get a grounded, evidence-backed answer in seconds — sourced directly from their own documents, shaped by their own style guides and templates.

---

## 2. The User Journey

### 2.1 First-Time Experience

```
Landing Page → Sign Up → Register Business → Dashboard → Upload Documents → Ask AI
```

1. **Sign up** — Email/password registration
2. **Register your business** — Select your domain (Legal, CA, Consulting) and subdomain (e.g., Civil Litigation, Tax Compliance). This determines which AI tools appear in your workspace.
3. **You're immediately active** — No approval wait. Business is set to ACTIVE on registration. A default "General" project is auto-created.
4. **Upload documents** — PDF, DOCX, DOC, TXT (up to 10MB). Documents are stored in S3, then automatically processed: parsed → chunked → embedded → stored as searchable vectors.
5. **Start asking questions** — The "Ask AI" chat interface is ready. Ask about your documents, use specific tools, or let the AI decide what tools to use.

### 2.2 Day-to-Day Experience

The platform has two main zones:

| Zone | URL | Purpose |
|------|-----|---------|
| **Dashboard** | `/my/dashboard` | "What needs my attention?" — Alerts, usage vitals, account health |
| **My Business** | `/my/business` | "My operational workspace" — Documents, projects, tools, knowledge base, analytics |
| **Ask AI** | `/my/ask` | The AI chat interface — the core product surface |

#### The Ask AI Chat Interface

This is the heart of OmInsights. A user opens Ask AI and sees:

- **Session sidebar** — All past conversations, with title, date, and AI-generated summary preview (eye icon)
- **Message area** — Full conversation history with markdown rendering, tool badges, and source references
- **Input bar** with three pickers:
  - 🔧 **Tool picker** — Select specific AI tools (or let the AI auto-select)
  - 📄 **Document picker** — Scope the query to a specific document
  - 📚 **KB picker** — Attach specific knowledge base entries (templates, style guides) with a token budget meter
- **Suggested prompts** — For new conversations, quick-start suggestions

#### Document Chat (Scoped Conversations)

Users can also chat directly with a single document via a modal opened from the documents list. This uses a deterministic session ID (`doc_chat_{document_id}`) so the conversation persists and can be resumed. The query is automatically scoped to only that document's chunks, and the AI tool is forced to `document_search` to avoid unnecessary LLM tool selection latency.

### 2.3 My Business Workspace

The workspace is a sidebar-driven command center with these sections:

| Section | What It Does | Status |
|---------|-------------|--------|
| **Overview** | At-a-glance stats: projects, documents, tools available | ✅ Live |
| **Projects** | Organize documents into logical groups (e.g., "Smith v. Jones Case") | ✅ Live |
| **Documents** | Upload, list, search, delete documents. Chat with individual documents. | ✅ Live |
| **AI Tools** | Browse the tool catalog, see which tools are available for your domain/tier | ✅ Live |
| **Knowledge Base** | Create and manage templates, style guides, and instructions that shape AI responses | ✅ Live |
| **Tool Requests** | Request new tools, discover and upvote requests from other businesses | ✅ Live |
| **Workflows** | Multi-step automated AI workflows | 🔜 Coming Soon |
| **AI Agents** | Autonomous agents that act on your behalf | 🔜 Coming Soon |
| **Analytics** | Query volume, tool usage, response quality metrics | 🏗️ Placeholder |

---

## 3. System Architecture

### 3.1 Service Map

OmInsights runs as **4 independent microservices** plus a frontend:

```
┌──────────────────────────────────────────────────────────────┐
│                     Angular OmInsights UI                      │
│              (SPA — S3 + CloudFront in prod)                  │
└──────────────┬──────────────────────────────┬─────────────────┘
               │ REST API                     │
               ▼                              │
┌──────────────────────────┐                  │
│    Business Service      │                  │
│    (FastAPI — Lambda)    │                  │
│                          │                  │
│  • Auth (JWT)            │                  │
│  • Business CRUD         │                  │
│  • Document management   │                  │
│  • Session persistence   │                  │
│  • KB management         │                  │
│  • Tool catalog          │                  │
│  • Query proxy → CE      │                  │
└──────┬──────────┬────────┘                  │
       │          │                           │
       │  HTTP    │ S3/SQS trigger            │
       ▼          ▼                           │
┌───────────┐  ┌─────────────────┐            │
│  Context  │  │ File Processing │            │
│  Engine   │  │   (Lambda)      │            │
│  (ECS)    │  │                 │            │
│           │  │ • Download      │            │
│ • Query   │  │ • Parse         │            │
│   pipeline│  │ • Chunk         │            │
│ • Memory  │  │ • Embed         │            │
│ • Cache   │  │ • Store vectors │            │
│ • KB      │  └─────────────────┘            │
│ • LLM     │                                 │
└─────┬─────┘                                 │
      │ MCP Protocol                          │
      ▼                                       │
┌─────────────────┐                           │
│   MCP Server    │                           │
│   (ECS)         │                           │
│                 │                           │
│ • Tool registry │                           │
│ • Tool executor │                           │
│ • Vector search │                           │
│ • LLM drafting  │                           │
└─────────────────┘                           │
                                              │
           ┌──────────────────────────────────┘
           │ Shared Data Layer
           ▼
┌────────────────────────────────────────────┐
│  MongoDB Atlas          │  Redis           │
│  • business-service DB  │  • Session cache │
│  • context-engine DB    │  • Dedup guard   │
│  • mcp-server DB        │  • Semantic cache│
│                         │                  │
│  S3                     │                  │
│  • Document storage     │                  │
└────────────────────────────────────────────┘
```

### 3.2 Who Does What

| Service | Responsibility | Runtime | Key Design Choice |
|---------|---------------|---------|-------------------|
| **Angular UI** | All user-facing interactions. No direct access to CE or MCP. | S3 + CloudFront | Zero knowledge of AI internals — talks only to BS |
| **Business Service** | Authentication, authorization, business/document/session CRUD, query proxying to CE | AWS Lambda (via API Gateway) | Acts as a security boundary — UI never touches CE directly. Injects `business_id` from JWT, never trusts client-supplied values. |
| **Context Engine** | The AI brain — orchestrates the full query pipeline: cache → memory → needs detection → KB resolution → tool discovery → LLM → persist | AWS ECS (always-on) | Stateless per request, but session-aware. Knows nothing about business domains — behavior is driven by YAML templates and MCP metadata. |
| **MCP Server** | Tool registry and execution. Owns the tool catalog, runs vector search, calls LLMs for drafting/analysis. | AWS ECS | Follows the MCP (Model Context Protocol) standard. Tools are data, not code — each tool is a row in MongoDB with execution templates. |
| **File Processing** | Document ingestion pipeline: download → parse → chunk → embed → store | AWS Lambda (Docker) | Triggered by SQS in prod, HTTP in dev. Writes chunks to `business-service.document_chunks` with vector embeddings. |

### 3.3 How a Query Flows (End-to-End)

When a user types "What are the key risks in my vendor agreement?" in Ask AI:

```
1. UI → BS     User sends query via POST /v1/query with JWT
2. BS          Validates JWT, injects business_id + user_id from token (ignores client values)
3. BS → CE     Proxies to POST /v1/context-engine (55s timeout)
4. CE          Checks 4-layer cache (exact hash → semantic similarity)
5. CE          Loads session memory from Redis (24h TTL, falls back to MongoDB)
6. CE          DeterministicContextNeedsDetector classifies the query type
7. CE → BS     Resolves Knowledge Base entries from BS internal API
8. CE → MCP    Discovers available tools via MCP protocol
9. CE          LLM selects which tools to use (or uses user's explicit selection)
10. CE → MCP   Executes selected tools (e.g., document_search + risk_analyzer)
11. MCP        Runs vector similarity search against document chunks, calls LLM for analysis
12. MCP → CE   Returns tool results as artifacts
13. CE         Composes prompt: system instructions + session history + KB entries + tool evidence + user query
14. CE         Calls LLM for final answer generation
15. CE         Returns response to BS (with sources, tool usage, token stats, warnings)
16. CE         Fires background tasks: update session in Redis, persist to MongoDB, emit turn signals
17. BS → UI    Proxies CE response to frontend
18. UI         Renders markdown response with tool badges, source citations, and trace metadata
19. UI → BS    Saves the conversation messages to MongoDB via session sync
```

**Total latency:** Typically 3–8 seconds for simple queries; 15–25 seconds for complex drafting/analysis tools.

---

## 4. Key Product Capabilities

### 4.1 AI Tools (8 System Tools Live)

| Tool | Category | What It Does | Avg. Latency |
|------|----------|-------------|-------------|
| `document_search` | Search | Vector similarity search across user's document chunks | ~2s |
| `document_analyzer` | Analysis | Deep analysis of document content, themes, and structure | ~8s |
| `contract_analyzer` | Analysis | Clause extraction, obligation identification, risk flags for contracts | ~10s |
| `risk_analyzer` | Analysis | Risk assessment across legal, financial, and compliance dimensions | ~17s |
| `financial_analyzer` | Analysis | Financial data extraction and analysis from documents | ~8s |
| `legal_research` | Lookup | Research legal precedents, statutes, and case law | ~6s |
| `draft_generator` | Generation | Draft legal notices, letters, briefs, and memos | ~14s |
| `tax_advisor` | Lookup | Tax compliance analysis and advisory | ~6s |

**Tool selection works two ways:**
1. **Auto-select** — The LLM reads the user's query and decides which tools to use (default)
2. **Manual select** — User picks specific tools from the tool picker in the UI. This bypasses LLM tool selection entirely, saving ~1.5s latency.

**Custom tools** — Businesses can create their own tools via the workspace (currently in beta/paused for boundary hardening).

**Tool requests** — A community feature where businesses can request new tools and upvote requests from others, creating a demand-driven roadmap.

### 4.2 Knowledge Base

The Knowledge Base lets users create reusable content that shapes how the AI responds:

| Entry Type | Example | When It's Used |
|-----------|---------|---------------|
| `template` | "Legal notice format: [Header], [Body with §references], [Relief clause]" | When AI drafts similar documents |
| `style_guide` | "Always use formal English. Cite sections as §X(Y)(Z)." | Applied to every query (if `auto_apply` is enabled) or selectively via the KB picker |
| `terminology` | "PPA = Power Purchase Agreement" | Injected when relevant domain terms are needed |
| `instructions` | "Always check for limitation periods in dispute cases" | Applied as behavioral guardrails |

**Scope hierarchy:** Entries can be scoped at business level (applies to everything), domain level, project level, or document level.

**Auto-apply vs. Selective:** Entries marked `auto_apply: true` are automatically injected into every query's prompt. Others must be explicitly selected by the user via the KB picker in the chat input.

**Style extraction:** Users can paste a reference document, and the AI extracts style rules automatically (via CE's `/extract-style` endpoint), creating KB entries from existing writing patterns.

### 4.3 Session Memory & Conversation Persistence

Sessions are persisted at **three levels:**

| Level | Store | TTL | Purpose |
|-------|-------|-----|---------|
| **Short-term** | Redis (ElastiCache) | 24h sliding | Fast access for in-progress conversations. Updated on every turn. |
| **Long-term** | MongoDB (`context-engine.session_memory_checkpoints`) | Permanent | Rolling AI-compressed summaries. Created after 3+ turns. Enables cross-session recall. |
| **Full history** | MongoDB (`business-service.chat_sessions`) | Permanent | Complete message history with sources, tool usage, and trace metadata. Synced from UI after each response. |

**Cross-device sync:** Sessions are stored in MongoDB and loaded when the user logs in on any device. Local `localStorage` sessions are bulk-synced to the backend on login (insert-only — never overwrites newer backend data).

**Memory compression:** After a configurable number of turns, the session history is compressed by the LLM into a rolling summary to stay within token budget limits. Only the last 4 messages survive compression — older messages are captured in the summary.

### 4.4 Caching (4-Layer Architecture)

| Tier | Type | What It Does |
|------|------|-------------|
| **Tier 0** | Request dedup | Prevents identical in-flight requests from executing twice |
| **Tier 1** | Exact hash match | Same query + same session history → cached response |
| **Tier 2** | Semantic similarity | Similar query (>0.92 cosine similarity) with entity guard → cached response |
| **Tier 3** | Business-level invalidation | `DELETE /v1/context-engine/cache/{business_id}` clears all cache for a business (called after document upload/KB changes) |

**Fail-open design:** Cache failures never prevent a query from executing. If Redis is down, the cache layer is skipped and the full pipeline runs.

### 4.5 Document Processing Pipeline

```
Upload (BS) → S3 storage → SQS trigger → File Processing Lambda
                                              ↓
                                        Download from S3
                                              ↓
                                        Parse (PDF/DOCX/TXT)
                                              ↓
                                        Chunk (semantic splitting)
                                              ↓
                                        Embed (OpenAI text-embedding-3-small, 1536 dims)
                                              ↓
                                        Store chunks in MongoDB (business-service.document_chunks)
```

**Supported formats:** PDF, DOCX, DOC, TXT (10MB max)

**Contextual enrichment:** Each chunk is enriched with metadata (document title, section headers, page numbers) to improve retrieval relevance.

---

## 5. Multi-Tenancy & Security

### 5.1 Tenant Isolation

Every piece of data in the system is scoped by `business_id`:

- **Documents and chunks** → scoped by `business_id`
- **Sessions and messages** → scoped by `business_id` + `user_id`
- **KB entries** → scoped by `business_id`
- **Tool executions** → logged with `business_id`
- **Redis keys** → include `business_id` in the hash tag (`ctxeng:sess:{biz:user:sid}:history`)

**The Business Service is the security boundary.** It extracts `business_id` from the JWT token and overwrites any client-supplied value before forwarding to the Context Engine. The UI never has direct access to CE or MCP.

### 5.2 Authentication Flow

```
Sign Up → Receive JWT (access + refresh) → All API calls include JWT
                                              ↓
                                        BS validates JWT
                                        Extracts business_id + user_id
                                        Injects into CE request
```

The CE uses a lightweight API key (`X-API-Key` header) for service-to-service auth. In local dev, auth is skipped for convenience.

---

## 6. Domain Agnosticism & Extensibility

### 6.1 How New Verticals Are Added

OmInsights is designed so no code changes are needed to support a new business domain. The platform supports new verticals through **data-driven configuration:**

1. **Add the domain to the business model** — Legal, CA, Consulting, etc.
2. **Create tools for that domain** — Insert rows into `mcp-server.tools` with the `vertical` field set
3. **The CE auto-discovers tools** — Tool filtering by domain/tier happens at discovery time
4. **The UI auto-adapts labels** — Sidebar labels change per domain (e.g., "Documents" → "Case Files" for legal)

**No hardcoded domain logic exists in the Context Engine.** It's fully driven by templates, tool metadata, and KB entries.

### 6.2 How New Tools Are Added

Tools follow a "Tools as Data" pattern — each tool is a MongoDB document in `mcp-server.tools`:

```json
{
  "slug": "contract_analyzer",
  "name": "Contract Analyzer",
  "description": "Analyze contracts for key clauses, obligations, and risks",
  "category": "analysis",
  "vertical": "legal",
  "tier": "free",
  "enabled": true,
  "input_schema": {...},
  "output_schema": {...}
}
```

To add a new tool:
1. Insert a tool document into MongoDB
2. Create a handler (if native) or a prompt template (if template-based)
3. The tool is immediately available to businesses in matching verticals

### 6.3 Future Architecture Extensions

| Capability | Design Status | How It Extends |
|-----------|--------------|----------------|
| **Workflows** | Architecture designed (`future/WORKFLOW_ENGINE_ARCHITECTURE.md`) | A config-driven workflow engine that chains tools in multi-step DAGs, using the existing CE as the "brain" |
| **AI Agents** | UI placeholder exists | Autonomous agents that act on workflows without user intervention |
| **Streaming (SSE)** | Backlogged (BL-030) | Replace the current synchronous HTTP response with Server-Sent Events to eliminate the 3-15s wait before any text appears |
| **Multi-model support** | Architecture ready | CE's LLM client is abstracted — can swap between Bedrock Claude, OpenAI, or other providers |
| **External tool integrations** | Executor supports it | MCP tool executor already has `external` execution type for calling third-party APIs |

---

## 7. What's Strong vs. Where Gaps Exist

### ✅ Product & Architecture Strengths

| Strength | Why It Matters |
|----------|---------------|
| **Vertical-agnostic core** | Can expand to any profession (medical, real estate, etc.) without rewriting the engine |
| **Fail-open everywhere** | Redis down? Cache skipped. MCP down? Tools skipped, LLM still responds. Persistence fails? User still gets their answer. No single failure blanks the screen. |
| **Session persistence across devices** | Users can start a conversation on their phone and continue on desktop — MongoDB-backed sync |
| **Document-scoped chat** | Users can chat with a single document — a frequently requested feature that works well |
| **KB + style extraction** | Users can teach the AI their writing style, which no competitor offers at this granularity |
| **Tool request flywheel** | Community-driven tool prioritization creates a product feedback loop |
| **Clean tenant isolation** | Business data is isolated at every layer — Redis keys, MongoDB queries, and API auth all enforce boundaries |
| **Deterministic query classification** | 95% of queries are classified without an LLM call — sub-millisecond, saving cost and latency |

### ⚠️ Current Product & UX Gaps

| Gap | Impact | Priority |
|-----|--------|----------|
| **No streaming responses** | Users stare at a blank screen for 3-15s before seeing any text. This is the #1 UX problem. Most AI products stream tokens in real-time. | **P0** |
| **Analytics is a placeholder** | The analytics page returns hardcoded zeros. Businesses can't see query volume, tool usage, or ROI metrics. | **P1** |
| **Alerts & activity feed are empty** | Dashboard alerts and activity feed are designed but not wired to any backend. Dashboard feels hollow. | **P1** |
| **No notifications system** | No way to notify users when document processing completes, tool requests are fulfilled, or system events occur. | **P2** |
| **Custom tool authoring is paused** | Feature exists in code but is gated behind a feature flag (`is_custom_tool_authoring_enabled`). Boundary hardening needed before re-enabling. | **P2** |
| **Search is document-name only** | Can search documents by filename, but no semantic search across the document library from the UI (only through Ask AI). | **P2** |
| **No file preview** | Users can see document metadata but can't preview the actual document content in the UI. | **P3** |
| **No collaborative access** | One user per business. No team/role model for shared access to the same business workspace. | **P3** |
| **Query usage tracking is TODO** | Dashboard shows "0 queries" because the backend doesn't track query counts per business yet. | **P2** |

### 🔧 Known Technical Gaps (from live data audit)

| Issue | What It Means |
|-------|--------------|
| Tool metadata is incomplete | All 8 tools are missing `provides`/`requires`/`side_effect` fields — the artifact DAG scheduling system (which enables smart tool ordering) is built but inert until metadata is seeded |
| Embedding label mismatch | Stored chunks say "Bedrock Titan" but have OpenAI-dimension embeddings (1536). Must be resolved before deploying with a different embedder |
| `turn_signals` collection doesn't exist | The analytics pipeline is wired end-to-end in code but the MongoDB collection for turn signals was never created — analytics data is being silently lost |
| `draft_generator` P95 = 53 seconds | Exceeds all timeout budgets. Complex drafts will timeout for ~5% of users |

---

## 8. Data Architecture (What Lives Where)

### MongoDB Atlas (3 databases)

| Database | Collections | Owner |
|----------|------------|-------|
| `business-service` | `users`, `businesses`, `documents`, `document_chunks`, `projects`, `chat_sessions`, `knowledge_base_entries`, `tool_requests` | Business Service |
| `context-engine` | `session_memory_checkpoints` | Context Engine |
| `mcp-server` | `tools`, `tool_executions` | MCP Server |

### Redis (ElastiCache Serverless)

| Key Pattern | Purpose |
|-------------|---------|
| `ctxeng:sess:{biz:user:sid}:history` | Session message history (LIST) |
| `ctxeng:sess:{biz:user:sid}:meta` | Session metadata / timestamps (HASH) |
| `ctxeng:user_sessions:{biz}:{user}` | Set of session IDs per user (SET) |
| Cache keys | Exact dedup + semantic cache entries |

### S3

| Path Pattern | Purpose |
|-------------|---------|
| `documents/{business_id}/{document_id}.{ext}` | Raw uploaded files |

---

## 9. Production Infrastructure

| Component | Runtime | Scaling |
|-----------|---------|---------|
| **Angular UI** | S3 + CloudFront | Static — infinite scale |
| **Business Service** | AWS Lambda behind API Gateway (REST) | Auto-scales per request. 60s hard timeout. |
| **Context Engine** | AWS ECS (Fargate) | Always-on containers. Horizontally scalable. |
| **MCP Server** | AWS ECS (Fargate) | Always-on. Co-scales with CE. |
| **File Processing** | AWS Lambda (Docker image) | Triggered by SQS. Scales per upload. |
| **MongoDB** | Atlas (M10+ cluster) | Managed scaling |
| **Redis** | ElastiCache Serverless | Auto-scales |

**Timeout Chain:**
```
Lambda (60s) → BS httpx (55s) → CE request_deadline (24s) → tool_execution (18s)
```

---

## 10. The Road Ahead

### Near-Term (Next 1-2 Months)
1. **Response streaming (SSE)** — Eliminate the blank-screen wait. Highest UX impact.
2. **Seed tool metadata** — Activate the artifact DAG scheduling so tools execute in dependency order.
3. **Wire analytics** — Real query counts, tool usage stats, and latency metrics on the dashboard.
4. **Activate alerts/activity feed** — Make the dashboard feel alive with document processing notifications and usage milestones.

### Medium-Term (3-6 Months)
5. **Workflow engine** — Multi-step AI workflows (e.g., "For every new contract: analyze → extract risks → draft review letter").
6. **Re-enable custom tools** — With hardened validation, let businesses create their own AI tools.
7. **Team access** — Multiple users per business with role-based permissions.
8. **Document preview** — In-app document viewer with page-level navigation.

### Long-Term (6-12 Months)
9. **AI agents** — Autonomous agents that execute workflows on triggers.
10. **Multi-vertical expansion** — Medical, real estate, HR verticals with their own tool catalogs.
11. **Enterprise tier** — Bring-your-own-LLM, private deployments, SSO integration.
12. **Mobile app** — Native iOS/Android for on-the-go document access and AI queries.

---

> **Current readiness is layer-specific.** The core architecture has the right ownership boundaries for UI, Business Service, Context Engine, MCP, File Processing, and vertical depth, and unit-level guardrails now protect many of those contracts. Full production confidence still requires the next layers: deliberate integration tests, browser E2E, real-world legal workflow simulation, adversarial/failure testing, and release smoke gates.
