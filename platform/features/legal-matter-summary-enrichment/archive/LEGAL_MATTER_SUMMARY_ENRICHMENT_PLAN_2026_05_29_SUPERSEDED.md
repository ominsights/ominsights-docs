# Legal Matter Summary Enrichment Plan

> NOT CURRENT RUNTIME TRUTH as of 2026-05-29.
>
> Problem 5 replaced this patch-enrichment design with user-triggered,
> delta-aware complete brief refreshes through `legal_case_intelligence_brief`.
> Problem 6 added observe-first Legal intelligence QA and the
> `legal_case_intelligence_faithfulness_judge` tool. Do not implement new work
> from this document unless you are explicitly researching historical context.
> Current guidance lives in:
>
> - `platform/features/legal-court-intelligence/LEGAL_COURT_INTELLIGENCE_LAYER_PLAN.md`
> - `verticals/legal/LEGAL_MATTER_TRUST_ARCHITECTURE_PROBLEMS_1_TO_6_2026_05_29.md`

Status: historical design, superseded
Owner: Business Service Legal vertical, with MCP tool metadata support

## Mental Model

Initial CNR summary generation creates the stable lawyer-facing case mental model. Summary enrichment is different: it reads only new matter sources, proposes source-backed live-state patches, and lets Business Service apply those patches deterministically.

The product promise is stability plus traceable improvement. Lawyers should feel: "The system found new source-backed changes," not "AI rewrote my matter again."

```text
Initial generation:
  matter_brief
    -> legal_research_query_builder
    -> legal_authority_search
    -> precedent_research
    -> legal_case_summary_generation
    -> BS stores completed matter_ai_summary

Enrichment:
  existing completed summary
  + MatterSourcePacket delta
  + optional evidence_chunks from delta documents
    -> legal_case_summary_enrichment
    -> matter_ai_summary_patch
    -> BS deterministic patch applier
    -> BS stores new completed enrichment version
```

## Architecture Laws

- Enrichment patches live state. It does not regenerate stable legal memory.
- `case_overview`, `precedent_summary`, and `research_results` are frozen during enrichment.
- `current_status` is projected deterministically by Business Service from court data. MCP cannot patch it.
- BS owns durable summary state, summary versioning, source ledger, source refs, and patch application.
- MCP owns the template prompt/schema for `legal_case_summary_enrichment`.
- CE remains generic: structured extraction, request metadata artifacts, optional evidence planning, no Legal-specific routing.
- Obligations and readiness never trust summary prose as source truth. They may use `source_signal_hints` only as routing hints and must verify against source text.
- Precedent research reruns only when a separate explicit research-refresh trigger exists.

## Checkpoints

| Checkpoint | Deliverable | Review Gate |
|---|---|---|
| CP0 | Plan doc and playbook decisions | Docs live under `platform/features`; playbooks carry compact durable law |
| CP1 | Summary persistence version fields and indexes | Existing initial generation remains idempotent |
| CP2 | Source ledger, source manifest, source packet, trust states | Delta includes linked-after-summary and changed-after-summary sources |
| CP3 | Patch applier and source ref resolver | Invalid patch cannot mutate a summary |
| CP4 | MCP enrichment tool seed | Seed validates; schema rejects full summary rewrites |
| CP5 | BS route, SQS message, worker dispatch | Failed enrichment leaves current summary visible and retryable |
| CP6 | CE and FP-boundary behavior verification | Request metadata artifact injection and `skip_cache=true` remain generic; FP status changes are reconciled by BS without fake callbacks |
| CP7 | QA | Targeted BS, MCP, and CE tests pass |

## Contracts

### Summary Input Hash

```text
initial/court_refresh:
  summary_input_hash = source_normalized_hash

enrichment:
  summary_input_hash = sha256(stable_json({
    generation_mode: "enrichment",
    base_summary_id,
    source_delta_hash,
    delta_document_ids: sorted(...),
    delta_note_ids: sorted(...),
    delta_court_snapshot_ids: sorted(...),
    delta_removed_source_ids: sorted(...),
    schema_version: "matter_source_packet.v1"
  }))

idempotency_key = matter_ai_summary:{matter_id}:{summary_input_hash}
```

### Summary States

```text
pending -> completed
pending -> failed
failed -> pending on retry of same summary_input_hash
completed -> stale when court snapshot changes
completed -> superseded when enrichment succeeds
stale and superseded are historical terminal states
```

If court refresh starts while enrichment is pending, the enrichment fails with `superseded_by_court_refresh`. If an enrichment worker starts against a base summary that is no longer latest completed, it fails before calling CE.

### MatterSourcePacket

`MatterSourcePacket` is Legal-owned and reusable by future obligations and readiness.

```json
{
  "schema_version": "matter_source_packet.v1",
  "matter_id": "matter_123",
  "core_matter_facts": {},
  "base_summary": {
    "summary_id": "summary_1",
    "completed_at": "...",
    "summary_sections": {},
    "research_results": {}
  },
  "source_delta": {
    "delta_hash": "...",
    "documents": [],
    "lawyer_notes": [],
    "court_snapshot_changes": [],
    "removed_sources": [],
    "source_refs": []
  },
  "source_manifest": {},
  "source_coverage": {},
  "trust_states": {}
}
```

Packet budget defaults to 14000 serialized characters. Keep source delta, source refs, trust states, and core identifiers first. Compact old research results and verbose excerpts before source labels or IDs.

Court refreshes write the latest `court_snapshot` into `MatterSourceLedger`. The ledger entry stores compact signal metadata so summary refresh can reason from the source ledger without reading the separate change-signal collection:

```json
{
  "source_type": "court_snapshot",
  "source_id": "snapshot_123",
  "metadata": {
    "refresh_reason": "court_refresh",
    "summary_relevant_signal_count": 3,
    "highest_signal_severity": "critical",
    "summary_relevant_signals": []
  }
}
```

Critical and high signals are always included in the packet. Medium signals are included within budget. Low signals remain in `vertical_legal_change_signals` but do not enter the summary packet by default. The summary route reports `refresh_mode`, `court_signal_count`, and `highest_signal_severity` so the UI can explain whether the next action is enrichment, court refresh, research refresh suggestion, or no delta.

Implementation rule: prompt packet trimming must not corrupt durable source state. BS computes the full source manifest and full source delta for idempotency, but a completed enrichment summary stores only the source manifest actually represented by the capped prompt packet. Large delta sets may be partially represented in the prompt packet with `truncated_for_prompt` and omitted counts; omitted sources must remain outside the completed summary manifest so a later refresh can still pick them up.

### Source Manifest

The manifest fingerprints all sources represented by a summary.

```json
{
  "schema_version": "matter_source_manifest.v1",
  "court_snapshot": {"source_id": "snap_789", "source_hash": "abc123", "updated_at": "..."},
  "documents": [{"source_id": "doc_123", "source_hash": "def456", "linked_at": "...", "updated_at": "..."}],
  "notes": [{"source_id": "note_1", "source_hash": "ghi789", "updated_at": "..."}]
}
```

Delta includes sources linked or updated after base summary completion, sources missing from the base manifest, sources whose hash changed, and sources represented in the base manifest that are no longer linked. Source removals are first-class because live-state enrichment may need to mark a source ref removed or add a lawyer attention point such as "the evidence document previously represented in this summary is no longer linked."

Document-processing status changes do not require a synthetic Business Service callback. File Processing owns status writes to `documents`; Business Service recomputes source hashes from current document metadata when status or refresh routes load the matter. This keeps the boundary real and prevents a non-existent callback path from becoming architectural folklore.

### Patch Contract

The patch contract allows controlled live-state operations:

- `upsert` on `risk_flags`, `lawyer_attention_points`, and `key_issues`
- `resolve` on `risk_flags`, `lawyer_attention_points`, and `key_issues`
- `add_ref` on `source_refs`
- `remove_ref` on `source_refs`

Every operation carries `stable_key`, `reason`, and resolvable `source_refs`. `resolve` marks an item resolved and keeps it visible for audit; it does not remove the item. Display caps are UI hints, not persistence limits: BS stores all items and may mark overflow with `below_display_cap`.

BS rejects replace, refine, rewrite, delete, reorder, unknown sections, missing reasons, unresolved source refs, MCP attempts to patch `current_status`, and base summary mismatch. Accepted enrichment creates a new summary version and marks the base summary `superseded` only after the new version is stored.

Hard-deleting a matter deletes Legal summary rows and source-ledger rows as part of the matter cascade. Those records are product state for the matter, not shared telemetry.

The user-triggered refresh route is an AI action. It checks the `query` entitlement before queuing a refresh when a delta exists and records usage only when a new enrichment run is queued.

## MCP Tool Prompt

`legal_case_summary_enrichment` is explicit-only and produces `matter_ai_summary_patch`. It must preserve prior sections, avoid new precedents, and return strict JSON. The prompt must say:

```text
You do not rewrite completed summaries. You propose source-backed live-state patches only.
Preserve the lawyer's existing mental model.
Do not set or patch current_status.
Use only the supplied matter_source_packet and evidence_chunks.
Do not create new precedent research.
Obligation and readiness outputs are routing hints only.
Every patch operation must include stable_key, reason, and source_refs.
```

## Evidence Strategy

Enrichment uses scoped vector search over delta document IDs. The query is deterministic and focused on risks, duties, deadlines, obligations, missing documents, admissions, limitation, and next-hearing preparation. It does not load all chunks and it does not search the full project unless BS supplies that scope explicitly.

The query may include the existing summary's key issues as retrieval hints, but those hints are not treated as complete truth. If the initial summary missed an issue, enrichment should surface it as `source_signal_hints.new_issue_candidates` from source-backed deltas rather than silently rerunning precedent research or rewriting the base summary.

Removed sources do not trigger document search. They travel only in `MatterSourcePacket.source_delta.removed_sources` so the enrichment tool can propose source-backed caution, `remove_ref`, or live-state patches.

## Future Reuse

- Obligation extraction consumes `MatterSourcePacket`, `source_signal_hints.possible_obligations`, and exact source refs. It verifies from source chunks.
- Readiness consumes latest summary for orientation, verified obligations for truth, source coverage for missing inputs, and source refs for actions.
- Future auto-refresh can use `pending_summary_delta_count` and scheduled debounce. The go-live behavior remains user-triggered.
