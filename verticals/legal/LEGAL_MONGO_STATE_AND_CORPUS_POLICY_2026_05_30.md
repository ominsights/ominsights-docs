# Legal Mongo State And Raw Corpus Policy

Status: current reference, not implementation law  
Date: 2026-05-30  
Owners: Business Service Legal vertical

## Why This Exists

Problem 7 cleaned up the Legal vertical from the perspective of future engineers and future service extraction.

The goal is not the fewest Mongo collections. The goal is the fewest unclear ownership boundaries. Distinct product truths stay separate, and generated or workflow state gets bounded retention.

The one exception to aggressive pre-prod cleanup is the raw provider payload corpus. Current Legal matter rows, summaries, packets, observations, and signals are test state. Raw eCourts payloads are learning material for future normalizer, source-view, source-ledger, and CE packet improvements.

## Collection Policy

| Collection | Kind | Keep separate because | Retention |
|---|---|---|---|
| `vertical_legal_matters` | Lean projection | Lawyer-visible current state and workspace fields | Active until matter delete |
| `vertical_legal_court_snapshots` | Provider evidence | Refresh baseline, raw-source diffing, audit hashes | Latest active raw snapshots retained by repository compaction; previews/deleted snapshots TTL |
| `vertical_legal_matter_timeline` | Event history | High-cardinality hearings/orders/notes should not bloat matter rows | Active until matter delete |
| `vertical_legal_action_ledger` | Workflow state | Obligations, directions, proof links, and review state need separate lifecycle | Active until matter delete |
| `vertical_legal_change_signals` | Lawyer review signals | Signals are reviewable deltas, not matter fields | Active until matter delete |
| `vertical_legal_matter_source_ledger` | Active source fingerprints | Drives brief refresh status without becoming summary history | Active until matter delete |
| `vertical_legal_matter_ai_summaries` | Versioned generated artifacts | Async retries, stale visibility, superseding, and audit need durable versions | Active until matter delete |
| `vertical_legal_readiness_packets` | Generated packet | Latest readiness is useful; older generated packets are not evidence | Latest active packet retained; older packets TTL |
| `vertical_legal_ai_extraction_runs` | Workflow run state | Candidate extraction retries and degradation state | Terminal rows TTL |
| `vertical_legal_intelligence_rules` | Runtime QA policy | Mongo is the runtime rule registry; YAML is seed/default only | Retained until disabled/deleted by operator |
| `vertical_legal_intelligence_observations` | Observe-only QA data | Monthly learning loop needs findings, verdicts, and review status | Retain important/unreviewed; compact reviewed low-value rows over time |
| `vertical_legal_intelligence_judge_jobs` | Async workflow state | Queue/job state is not observation truth | Terminal rows TTL |
| `vertical_legal_deleted_matters` | Tombstone | Short-lived dedupe/provider safety after hard delete | TTL |

## What Must Not Be Merged

- Do not merge source ledger rows into summaries. The ledger is current active-source state; summaries are versioned generated outputs.
- Do not merge change signals into matters. Signals need lawyer review lifecycle.
- Do not merge raw court snapshots into matter rows. Matter rows are lean projection.
- Do not merge judge jobs into observations. Jobs are queue state; observations are QA truth.
- Do not store duplicate readiness `source_map` when it is identical to `source_list`; derive response aliases at the repository boundary.

## Field Ownership Policy

Problem 7.1 tightened field-level storage without weakening the trust model.

| Field family | Durable home | Rule |
|---|---|---|
| Source evidence | `vertical_legal_court_snapshots.raw_payload`, hashes, and embedded `source_index` | Preserve by retention policy. This is the corpus-learning and audit source. |
| Lawyer surface | Matter rows, timeline rows, action ledger rows, readiness response fields | Store only values the UI, AI packet, source ledger, or service workflow reads. |
| QA governance | `vertical_legal_intelligence_observations` | Keep observations reviewable; compact low-value reviewed rows later rather than deleting the learning loop. |
| Workflow state | extraction runs, judge jobs, superseded readiness packets | TTL terminal/generated state when it no longer affects product behavior. |
| Debug-only raw paths/excerpts | provider draft objects and court snapshot `source_index` | Do not duplicate raw paths, raw keys, or bounded raw excerpts into permanent matter timeline/action rows. |

The important line is source evidence vs debug duplication. Raw provider path data is valuable, but it belongs in the snapshot `source_index`. Timeline rows should keep `source_ref`, `source_snapshot_id`, provenance, and lawyer-visible event fields, then resolve raw-path proof through the snapshot when support or corpus analysis needs it.

Runtime packets may hydrate `source_index` back into an in-memory normalized payload for CE source-ref guidance. That is not a storage contract. Do not reintroduce duplicate `normalized_payload.source_index` persistence just because summary packet builders consume that runtime shape.

When active snapshots are compacted, the raw path/excerpt proof can remain in `source_index`, but metadata must say `raw_payload_retained=false`. Support engineers should not be sent looking for raw blobs that retention already removed.

## Raw Corpus Preservation

Before dropping legacy `vertical_legal_court_imports` or resetting Legal test data, run:

```bash
cd /Users/yaswanthmuppala/Om_Projects/om-insights-business-service
python -m scripts.legal.export_legal_raw_payload_corpus --output-dir /path/outside/repos/legal-corpus-YYYYMMDD
python -m scripts.legal.export_legal_raw_payload_corpus --output-dir /path/outside/repos/legal-corpus-YYYYMMDD --verify-only
```

The export writes:

- JSONL rows containing raw payloads and source metadata.
- A manifest containing counts, hashes, CNR coverage, source collections, and payload shapes.

The export script refuses to overwrite an existing corpus unless `--overwrite` is passed. Use `--verify-only` for checks; do not re-export into the same directory after cleanup.

Only after the manifest verifies should an operator run guarded cleanup:

```bash
python -m scripts.legal.cleanup_legal_vertical_test_data \
  --corpus-manifest /path/outside/repos/legal-corpus-YYYYMMDD/legal_raw_payload_corpus_manifest.json \
  --confirm-test-data-reset \
  --drop-legacy-imports \
  --prune-stale-fields \
  --clear-test-data \
  --drop-empty-collections
```

Local Problem 7 cleanup on 2026-05-30 exported 285 raw payloads across 87 CNRs before dropping the legacy import collection and clearing disposable Legal test rows. The export lives outside service repos at:

```text
/Users/yaswanthmuppala/Om_Projects/legal_raw_payload_exports/problem7-2026-05-30/
```

After `--drop-empty-collections`, Legal collections may be absent from local/pre-prod Mongo until the app writes new Legal state or `scripts/setup_mongodb_indexes.py` recreates indexes. That is expected and preferable to keeping empty dead collection shells.

The cleanup script also compares the manifest against current raw-payload rows before destructive actions. If any raw payload was imported after the export, cleanup must stop and the corpus must be re-exported.

## What Corpus Can Improve

Raw corpus analysis can improve:

- trusted `court_record_facts` path coverage
- eCourts source-view family extraction and identity keys
- source-diff materiality rules
- source-ledger fingerprint noise filtering
- CE intelligence packet evidence selection
- deterministic Legal intelligence rule candidates

Raw corpus analysis cannot solve:

- provider scrape lag or rate limits
- legal merits
- jurisdiction-specific authority strength
- lawyer strategy or risk tolerance
- completeness of external legal research

The rule is simple: corpus promotes deterministic source-backed product behavior. It does not become trusted facts by itself.

## Monthly Review Loop

Every 1,000 new real CNR imports or every 30 days after launch:

1. Export or sample new raw payloads and inspect provider-shape drift.
2. Measure unknown source-view QA candidates by court type, status, and case type.
3. Identify source-diff false positives that lawyers ignored.
4. Identify stale-brief complaints where source ledger stayed clean.
5. Add only deterministic, source-backed rules with fixtures.
6. Update this document when a collection purpose, retention rule, or corpus use changes.
