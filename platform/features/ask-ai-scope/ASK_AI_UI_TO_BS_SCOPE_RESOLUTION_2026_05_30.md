# Ask AI UI To Business Service Scope Resolution

Version: v0.3
Last updated: 2026-05-30
Status: current implementation reference for UI, BS, and CE selected-record working memory
Audience: UI, Business Service, Context Engine, Legal vertical agents

## Purpose

This note documents the agreed Ask AI scope model from UI selection through
Business Service scope resolution and the first CE selected-record
working-memory primitive. It now reflects the implemented v1 runtime.

The goal is simple: the user should be able to select a matter, project,
document set, workspace, KB entry, or tool without learning our architecture.
The product should read that intent, keep one clear primary context, and answer
inside it without making the UI author trusted retrieval filters.

The newest alignment is narrow: do not disturb the existing CE conversation
recipe, session memory loading, or PostLLM checkpoint path. Add selected-record
working memory as its own small primitive and let the prompt builder consume one
effective record context.

## Current Runtime Truth

Live code already follows the core direction:

- UI sends `selected_context` as a typed user mutation.
- UI does not send CE-shaped `filters`, `metadata`, `record_context`,
  `matter_id`, `project_id`, `record_scope`, or `document_filenames`.
- Business Service persists session `active_context` and `scope_revision`.
- If a later turn omits `selected_context`, Business Service keeps the stored
  `active_context`.
- Business Service resolves record scope through generic dispatch, not through
  UI or CE vertical-specific branching.
- Legal matter scope currently resolves matter details, timeline events,
  verified obligations, and linked document availability.
- Legal matter scope includes the latest completed intelligence brief as a
  derived `record_summary` source block when available. It is orientation only;
  current matter facts, timeline, directions, and linked documents remain fresher
  source blocks.
- CE receives `record_context` from BS on first or rebuilt selected-record turns.
  For ordinary follow-ups, BS can send the same record identity and
  `record_context_hash` while CE hydrates the exact hot packet it stored earlier.
- CE prompt building has one generic record-context prompt resource path. It
  must not add a second prompt section that repeats the same selected-record
  facts.
- Existing CE session memory and PostLLM checkpointing are normal conversation
  memory. They are not selected-record product truth and should not become the
  v1 record-context fallback.

## Core Primitive

Ask AI context should be represented as one primary scope plus optional
additive context.

```text
primary_scope: general | workspace | record | documents
record: zero or one selected business record
documents: optional explicit document ids when compatible
knowledge: optional KB entry ids
tools: optional capabilities; tools do not mutate scope
```

Only one primary record is active at a time. A Legal matter and a workspace
project are both records. Selecting a project while a matter is active replaces
the matter. If the user wants evidence from another record, they should add
specific documents or KB, not make two records primary.

The unspoken truth: "matter + project + workspace all at once" looks flexible,
but it creates mushy answers. The product can be flexible with evidence while
staying strict about the user's primary mental frame.

## UI Contract

UI sends user intent, not trusted retrieval state.

### Matter Or Project Record Selection

The same payload shape is used whether the user launches Ask AI from a matter
detail page, selects a matter from the Ask AI picker, or later switches to a
project.

```json
{
  "query": "What should I understand about this?",
  "session_id": "session_123",
  "selected_context": {
    "action": "replace",
    "mode": "record",
    "record": {
      "domain": "legal",
      "kind": "matter",
      "id": "matter_123"
    },
    "origin": "record_route",
    "expected_scope_revision": 2
  }
}
```

For a project:

```json
{
  "selected_context": {
    "action": "replace",
    "mode": "record",
    "record": {
      "kind": "project",
      "id": "project_123"
    },
    "origin": "ask_ai_picker"
  }
}
```

### Document Selection

Documents may be the primary scope, or they may be explicit additional evidence
when a record is already active.

```json
{
  "selected_context": {
    "action": "add",
    "mode": "documents",
    "documents": {
      "ids": ["doc_1", "doc_2"]
    },
    "origin": "composer"
  }
}
```

UI may show filenames as labels, but document ids are the only retrieval intent
sent to BS. BS validates ownership and readiness.

### Workspace Selection

Workspace is a broad primary scope. It replaces record or document primary
scope.

```json
{
  "selected_context": {
    "action": "replace",
    "mode": "workspace",
    "origin": "scope_picker"
  }
}
```

Workspace should not be additive to matter scope. If a matter is selected and
the user chooses workspace, the active matter scope is cleared and workspace
becomes primary.

### KB Selection

KB is optional background context. It can travel with general, workspace,
document, or record scope.

```json
{
  "selected_context": {
    "action": "add",
    "knowledge": {
      "entry_ids": ["kb_1"]
    },
    "origin": "composer"
  }
}
```

BS validates that KB entries are active before converting them into CE metadata.

### Tool Selection

Tools are capability selection, not scope selection.

```json
{
  "selected_tools": ["document_search", "legal_case_answer"]
}
```

Selecting a tool while matter scope is active means "use this tool inside the
active matter context." It must not clear or broaden the scope by itself.

### Clear Context

```json
{
  "selected_context": {
    "action": "clear",
    "mode": "general",
    "origin": "composer"
  }
}
```

Clear returns the session to general Ask AI.

## Business Service Resolution

Business Service is the trust boundary between browser intent and CE execution.

For every Ask AI turn:

1. Resolve or create the canonical chat session.
2. Load the stored `active_context`.
3. Apply the incoming `selected_context` mutation if present.
4. Reject stale mutations when `expected_scope_revision` does not match.
5. Persist the next `active_context` and `scope_revision`.
6. Resolve trusted document, KB, workspace, or record context.
7. Build CE `filters`, `metadata`, and optional `record_context`.
8. Call CE.
9. Return CE response plus canonical `session_id`, `active_context`, and
   `scope_revision` to UI.

If the user sends no `selected_context`, BS keeps the stored active context.
This is what makes scoped chat feel sticky and human-predictable.

## Record Scope Resolution

Record scope is generic. CE and generic Shell do not need to know whether the
record is a Legal matter, workspace project, audit, engagement, or future
vertical object.

Business Service resolves records through the vertical dispatch registry:

```text
selected_context.record
  -> BS Ask AI session scope
  -> generic record-scope dispatcher
  -> vertical record resolver
  -> generic record_context payload
  -> CE request
```

For Legal matter today, the resolver reads:

- Matter fields.
- Timeline events.
- Obligations/directions.
- Active matter document links.
- Document readiness.

It returns bounded prompt-visible source blocks.

## Legal Matter Source Blocks

Current Legal matter scope should be thought of as a selected-record packet.

### Current Blocks

`record_details`

Current trusted matter fields and lifecycle summary, such as title, court,
case number, CNR, parties, client role, next date, limitation date, and case
lifecycle signal.

`record_events`

Recent court timeline events.

`record_actions`

Verified obligations or directions.

`record_documents`

Retrieval-ready linked matter documents and unready document counts.

### Agreed Target Block

`record_summary`

The latest completed Legal intelligence brief, compacted and labeled as derived
orientation context.

It should include:

- `summary_id`
- `completed_at`
- `brief_source_status`
- compact `summary_sections`
- optional `brief_change_summary.headline`
- a boundary note: this is a derived AI brief; prefer current record details,
  events, actions, and retrieved source evidence for exact dates, statuses, and
  current facts.

Why include it: the intelligence brief is already a human-readable summary of
the record. It gives Ask AI a stronger starting mental model for questions like
"what is this case about?" or "what are the key issues?"

Why label it carefully: a summary can be stale. It should orient answers, not
override fresher record facts, events, action state, or retrieved documents.

When implemented, CE's generic record-context source-type allowlist should add
`record_summary`. That source type must stay generic. Legal can populate it with
the latest intelligence brief, while a future vertical could populate it with
its own record summary.

## Permutation Rules

| User action/state | Primary scope after BS resolution | Additive context | Rule |
|---|---|---|---|
| General chat | `general` | Optional KB/tools | No record or document constraint. |
| Select matter | `record` | Matter-linked ready docs, optional KB/tools | Matter is primary. |
| Select project | `record` | Project-linked ready docs, optional KB/tools | Project is primary. |
| Matter then follow-up with no context change | `record` | Stored active context | BS keeps matter scope. |
| General turns 1-5, matter on turn 6 | `record` from turn 6 onward | Matter packet | Earlier general chat remains history, not scope. |
| Matter plus explicit documents | `record` | Explicit docs plus matter-linked ready docs | Matter remains primary; docs are extra evidence. |
| Matter plus KB | `record` | KB entries | KB is background guidance, not matter truth. |
| Matter plus selected tool | `record` | Tool capability | Tool does not alter scope. |
| Matter then workspace | `workspace` | Optional KB/tools | Workspace replaces matter. |
| Matter then project | `record` for project | Optional KB/tools | Project replaces matter because only one record can be primary. |
| Documents only | `documents` | Optional KB/tools | Document set is primary. |
| Documents then matter | `record` | Depending on action, explicit docs may stay as additive evidence | Matter becomes primary if action is replace; add is allowed only when UI is explicitly adding docs to record. |
| Clear context | `general` | Optional tools only if still selected | Record/doc/workspace context removed. |
| Stale scope revision | unchanged stored scope | none | BS returns `SESSION_SCOPE_CHANGED` with current `active_context`. |
| Selected record has no usable source | `empty_record` | none | BS returns safe empty-record response. It must not fall back to all documents. |

## BS To CE Boundary

After BS resolves scope, CE receives a trusted execution envelope.

For matter scope with extra selected documents:

```json
{
  "query": "What changed since the last hearing?",
  "session_id": "session_123",
  "business_id": "business_123",
  "user_id": "user_123",
  "filters": {
    "document_ids": ["matter_doc_1", "matter_doc_2", "extra_doc_9"]
  },
  "metadata": {
    "scope_mode": "record",
    "record_scope": {
      "domain": "legal",
      "kind": "matter",
      "id": "matter_123"
    },
    "record_context_hash": "hash_of_prompt_visible_record_packet",
    "record_context_version": "ask_ai_record_context_v1",
    "record_scope_context": {
      "label": "A v B",
      "linked_document_count": 3,
      "record_detail_count": 1,
      "event_count": 5,
      "action_count": 2,
      "source_block_count": 5,
      "source_types": [
        "record_details",
        "record_summary",
        "record_events",
        "record_actions",
        "record_documents"
      ],
      "has_record_context": true
    },
    "explicit_document_ids": ["extra_doc_9"],
    "additional_document_context": true,
    "kb_entry_ids": ["kb_1"]
  },
  "record_context": {
    "domain": "legal",
    "kind": "matter",
    "id": "matter_123",
    "label": "A v B",
    "source_blocks": [
      {
        "source_type": "record_details",
        "label": "Matter details",
        "content": "Court: ...\nCNR: ...\nNext date: ...",
        "count": 1
      },
      {
        "source_type": "record_summary",
        "label": "Latest intelligence brief",
        "content": "Derived brief completed at ...",
        "count": 1
      }
    ],
    "coverage": {
      "linked_document_count": 3,
      "skipped_unready_document_count": 0,
      "source_types": ["record_details", "record_summary"],
      "source_block_count": 2
    }
  }
}
```

This is the handoff line. CE may store and reuse this context only through the
selected-record working-memory primitive described below.

## Selected-Record Working Memory Alignment

This is the implemented CE direction for v1.

CE should not introduce a separate Ask AI recipe just to support record context.
Use the existing `conversational_query` recipe with a small, plug-compatible
pre-LLM step for selected-record memory. If record-scoped chat later becomes a
different product route, extract a dedicated recipe after real usage.

The CE primitive lives under:

```text
context_engine/memory/record_context/
```

The pure request parsing and prompt-resource helpers should stay under:

```text
context_engine/scope/record_context.py
```

The recipe step lives at:

```text
context_engine/pipeline/steps/pre_llm/record_context_memory.py
```

That step must be no-op unless BS supplied a selected record scope and a
compatible record-context hash. This protects general, workspace, document, KB,
and tool-only Ask AI from regressions.

## Do Not Change Existing Session Memory

The most important non-regression rule:

```text
Do not make SessionMemoryLoadingStep or PostLLM checkpointing produce
prompt-visible selected-record context in v1.
```

Reason:

- Session memory is conversation memory.
- Selected-record context is BS-owned product context.
- Mixing them risks duplicate prompt injection, stale record reuse, and
  cross-record contamination.

PostLLM checkpointing remains business as usual for conversation turns. It may
store response/session metadata the same way it does today, but selected-record
reuse should come only from the new record-memory primitive.

The v1 storage target is hot selected-record state, Redis-backed through a
separate `record_context_memory` store with in-memory fallback. It is namespaced
separately from conversation memory. Exact Redis keys are implementation detail,
but ownership is not: this is runtime session context, not durable product truth.

Do not persist active record context into checkpoints as a fallback in v1. If
Redis misses or TTL expires, BS can resend the bounded packet on a later turn.
That is simpler and safer than making old checkpoints silently authoritative.

## First Turn Flow

First selected-record turn:

1. UI sends typed `selected_context.record`.
2. BS resolves the authenticated record and builds a bounded prompt-visible
   record packet.
3. BS computes `record_context_hash` from that exact packet.
4. BS sends CE `metadata.scope_mode = "record"`, `metadata.record_scope`,
   `metadata.record_context_hash`, optional concrete document filters, and full
   `record_context`.
5. CE record-memory step validates scope/hash shape and writes hot session
   state with TTL.
6. Prompt builder consumes the request `record_context`.

The first turn may do a little more work. That is acceptable because it creates
the reusable selected-record working memory for follow-ups.

## Follow-Up Flow

Normal same-record follow-up:

1. UI sends the next query. If the visible context chip is unchanged, UI does
   not need to resend record facts.
2. BS keeps the stored `active_context`, sends the selected record identity and
   `record_context_hash`, and may omit full `record_context`.
3. CE record-memory step attempts hot reuse.
4. Prompt builder receives exactly one effective record context from either the
   request or hot session memory.

Reuse is allowed only when all gates pass:

- Same `business_id`.
- Same `user_id`.
- Same `session_id`.
- Same record `domain`, `kind`, and `id`.
- Same `record_context_hash`.
- Hot context is not expired.
- BS did not mark the turn as freshness-required or no-reuse.

If any gate fails, CE must not guess or hydrate a different record.

## Prompt Builder Rule

Only one component may produce prompt-visible reused record context:

```text
RecordContextMemoryStep
```

Prompt builder should receive one effective record context with a trace source:

```text
request_payload | hot_session_memory | none
```

Do not also let SessionMemoryLoadingStep convert checkpoint metadata into record
prompt resources. Do not inject both the request record context and the hot
record context. Duplication is not harmless here. It inflates tokens and can
make stale wording look more authoritative than fresh source facts.

## Record Context Hash Contract

`record_context_hash` is created by BS, not UI, CE, or MCP.

BS computes the hash from the exact prompt-visible selected-record packet it is
handing to CE. The hash should be stable over irrelevant noise and sensitive to
meaningful prompt-visible changes.

Include:

- `record_scope`: domain, kind, id.
- `record_context_version` or builder version.
- Source blocks that CE can show the model.
- Linked searchable document ids or retrieval scope included with the record.
- Compact source revisions for included sources when available.

Exclude:

- `request_id`, `session_id`, `trace_id`, and transient timestamps.
- `built_at` unless it is prompt-visible freshness text.
- Debug counts that do not affect prompt content.
- Ordering noise.
- Unrelated workspace metadata.
- Any database field not included in the CE-visible packet.

Quality rule:

```text
Correctness beats cache reuse, but the hash should track prompt-visible
meaning, not every row-level product mutation.
```

For Legal matter v1, the hash should change when included prompt-visible state
changes:

- Latest completed intelligence brief changes, if `record_summary` is included.
- Trusted matter details change, if included.
- Included timeline, hearing outcome, or direction/action text changes.
- Linked document scope or searchability changes.
- Prompt-visible source status changes, such as brief refresh available or
  document text pending.
- Record packet builder version changes.

The hash should not change just because an unrelated Legal DB field changed
outside the packet.

## Freshness And No-Reuse Signals

BS owns freshness interpretation because it owns product state and user intent.
CE should not parse Legal/provider meaning or silently call providers.

BS should rebuild or mark no-reuse when the user explicitly asks for fresh state
or the product knows the selected record changed.

Freshness-sensitive user language includes:

```text
latest, current, updated, changed, refresh, check updates, next date, today,
as of now, new order, after last check
```

Product invalidators include:

- Court refresh.
- Note edit.
- Document link or unlink.
- Hearing outcome.
- Brief refresh.
- Document processing completion that changes searchable evidence.
- Any record-source status that changes the visible record packet.

"Latest" means latest product-checked state unless we explicitly design a live
provider-refresh action. CE must not convert a freshness word into a provider
call on its own.

## Cache And Trace Rules

Response-cache correctness depends on record identity and hash.

If CE answers from hot selected-record memory, the response-cache signature must
still include compact record identity and `record_context_hash`. Otherwise a
cached answer from one record could contaminate another record.

If a record-scoped turn lacks both a full `record_context` and a stable
`record_context_hash`, v1 should avoid hot reuse and should bypass any semantic
cache path that cannot prove the selected record boundary.

Trace should include:

- `record_context_source`: `request_payload`, `stored_session_scope`,
  `hot_session_memory`, `none`, or
  `stale_not_used`.
- Record domain, kind, id.
- `record_context_hash`.
- Record context age or TTL status when reused.
- Reason reuse was refused, if refused.

These traces are how future agents debug wrong answers without guessing.

## Fallback Behavior

If no full request context exists and hot record memory is missing, expired, or
not safe to reuse, CE should still help the user from whatever trusted context
is available.

Allowed fallback answer bases:

- Explicit selected documents if BS supplied concrete filters.
- Conversation history.
- KB entries selected by the user and validated by BS.
- General model knowledge, clearly separated from selected-record facts.
- A cautious statement that selected-record details were unavailable for this
  turn.

Bad fallback:

```text
"Memory is stale, so I cannot help."
```

Better fallback:

```text
"I do not have fresh selected-record details in this turn. Based on the
documents/context available here..."
```

Never present stale next dates, court status, deadlines, or record facts as
current truth.

## MCP Boundary

MCP does not own selected-record memory.

MCP should continue to execute tools and document search from concrete inputs
such as `document_id`, `document_ids`, or `project_id`. It should not fetch a
matter, infer a selected record, or hydrate record context from session memory.

Record context is BS -> CE prompt context. Document retrieval is BS -> CE ->
MCP executable scope.

## Why Not Store Record Context In PostLLM

PostLLM storage is the normal recipe process for conversation persistence. It
is not the right place to make selected-record context authoritative in v1.

The user-visible problem is low-latency same-record follow-up. The lean answer
is hot selected-record state in CE plus BS-owned hash/freshness control. Adding
checkpoint fallback now increases stale-context risk before we have real usage
showing that Redis misses are a product problem.

Future checkpoint fallback can be revisited if:

- Redis TTL misses become common.
- BS packet rebuild latency is materially hurting Ask AI.
- We can prove checkpointed record context will not duplicate prompt resources.
- We can store only hash and compact metadata, not a hidden second record packet.

## Follow-Up Turns From The User's Point Of View

If a later turn omits `selected_context`, BS still keeps the stored session
`active_context`. That is the browser-to-BS product contract.

The CE implementation can then choose the cheapest safe source for the prompt:

```text
request record_context > hot selected-record memory > no selected-record context
```

The user experience must stay smooth either way. A missing hot snapshot should
not produce a hard block. It should either be repaired by BS sending a fresh
packet on that turn, or CE should answer from the remaining trusted context with
honest scope language.

## User Experience Rules

- The visible context chip is the user's mental model.
- If the chip says matter, Ask AI should behave as matter-scoped until the user
  clears or replaces it.
- Selecting a tool should never silently clear the chip.
- Selecting workspace should visibly replace matter/project context.
- Adding documents while a matter is active should feel like "include these
  documents for this matter", not "forget the matter."
- If a stale revision conflict occurs, UI should show the current active context
  from BS and let the user retry without reselecting everything.

## Failure And Degradation Rules

Stale scope mutation:

- BS returns `SESSION_SCOPE_CHANGED`.
- Payload includes current `active_context` and `scope_revision`.
- UI should refresh visible context and let the user retry.

Missing or unauthorized document:

- BS rejects the mutation.
- UI must not send filenames as a fallback retrieval source.

Record not found:

- BS returns record-specific not found or unsupported scope.
- UI should clear or replace context only after user action.

Empty selected record:

- If no details, events, actions, or ready documents exist, BS returns a safe
  empty-record answer.
- It must not broaden to workspace search.

CE failure after session creation:

- BS should include canonical `session_id`, `active_context`, and
  `scope_revision` in recoverable query errors when those were already resolved.
- This prevents UI from stranding temporary local sessions.

## Non-Goals

- This doc does not fully design future multi-record primary scope.
- This doc does not change MCP tools.
- This doc does not create multi-record primary scope.
- This doc does not let UI send trusted filters or record facts.
- This doc does not make AI summaries the source of truth for current legal
  facts.
- This doc does not make CE responsible for live provider refreshes.
- This doc does not add checkpoint fallback for selected-record context in v1.

## Implementation Touchpoints

Business Service:

- `services/ask_ai/session_scope.py`
- `services/ask_ai/record_context.py`
- `services/ask_ai/record_scope.py`
- `services/ask_ai/query_proxy.py` or equivalent CE request builder
- `services/verticals/dispatch/record_scope.py`
- `services/verticals/legal/adapters/dispatch.py`
- `services/verticals/legal/matters/lifecycle/scope.py`
- `repositories/verticals/legal/matters/summary/matter_ai_summary_repository.py`

UI:

- `src/app/features/owner/owner-chat/owner-chat.component.ts`
- `src/app/features/owner/owner-chat/owner-chat-composer-state.ts`
- `src/app/core/services/query.service.ts`
- `src/app/core/services/session.service.ts`
- `src/app/core/models/tool.model.ts`

Context Engine boundary files to inspect next:

- `context_engine/models/request.py`
- `context_engine/scope/record_context.py`
- `context_engine/memory/record_context/`
- `context_engine/fusion/prompt/prompt_builder.py`
- `context_engine/fusion/prompt/message_builder.py`
- `context_engine/pipeline/steps/pre_llm/record_context_memory.py`
- `context_engine/pipeline/steps/pre_llm/context_loading.py`
- `context_engine/cache/` or the current response-signature implementation
- `context_engine/memory/session_checkpoints/`

## Implemented V1 Details

The architectural direction is implemented with these concrete choices:

1. Hot-state shape: `RecordContextMemoryEntry` stores `business_id`, `user_id`,
   `session_id`, record identity, `record_context_hash`, version, full bounded
   `record_context`, and `stored_at`.
2. Storage: `RedisRecordContextMemoryStore` with in-memory fallback, configured
   by `record_context_memory.enabled`, `ttl_seconds`, and `max_payload_chars`.
3. Hash source: BS computes `record_context_hash` from prompt-visible source
   blocks plus record identity and document ids.
4. Reuse gates: BS only asks CE to hydrate ordinary follow-ups when the query is
   not freshness-sensitive, the active-context revision matches, the hash exists,
   the version matches, and the BS-side cached-at window is still valid.
5. CE hydrate gates: CE checks business, user, session, record identity, hash,
   and version before making hot memory prompt-visible.
6. Prompt rule: `PromptBuilder` adds record source blocks as budgeted
   `REFERENCE MATERIALS`; `DefaultMessageBuilder` adds one generic
   record-scoped instruction.
7. Cache rule: response-cache signatures include record identity plus
   `record_context_hash` and version, and degraded record-memory turns are not
   written to response cache.
8. Non-duplication rule: `SessionMemoryLoadingStep` and PostLLM checkpointing do
   not produce selected-record prompt resources.

## Review Checklist Before Implementation

- UI sends only typed `selected_context` and `selected_tools`.
- BS rejects browser CE filters and metadata.
- BS persists `active_context` and scope revision.
- BS supports one primary record at a time.
- Matter plus documents stays matter-primary.
- Workspace replaces record scope.
- Project replaces matter as primary record.
- Latest intelligence brief is included only as derived `record_summary`.
- Current record details/events/actions override stale summary wording.
- Empty record never broadens to workspace search.
- CE design explicitly distinguishes conversation memory from selected-record
  working memory.
- CE does not change existing SessionMemoryLoadingStep or PostLLM behavior for
  v1 selected-record reuse.
- CE prompt builder sees exactly one effective record context per turn.
- CE records whether record context came from request, hot session, or none.
- CE response cache includes record identity and hash whenever a record context
  shapes the answer.
- MCP receives only concrete document/project retrieval scope and never infers
  selected records.
- If hot memory misses, the product still answers helpfully without pretending
  to have fresh record facts.
