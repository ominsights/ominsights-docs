# Legal eCourts Refresh Freshness Proof

Status: current Problem 11.1 runtime reference.
Owner: Business Service Legal vertical.

## Product Invariant

Refresh accepted is not freshness proof.

Case Detail returned is not freshness proof when it follows an async refresh request.

Freshness proof comes from either:

- `entityInfo.dateModified` advancing beyond the previous saved provider timestamp.
- A canonical source-view hash change when `dateModified` is missing or malformed.

If neither proof exists, the product must keep showing the saved court record and say the court record is still updating. It must not mark `no_changes`, create a saveable import preview, update `last_synced_at`, or tell the lawyer the matter is current.

First import has a stricter rule because there is no saved matter baseline yet.
The first Case Detail response after refresh is only an observation. It becomes
saveable only when Business Service marks the import preview `source_settled`:
either a later poll advances `dateModified`, a later poll changes the canonical
source-view hash, or repeated observations remain stable through the import
settlement rule. Do not treat `dateModified` being after the refresh request as
freshness proof for first import.

## Why This Exists

The eCourtsIndia provider documents refresh as an async re-scrape. A refresh call can be accepted while the next Case Detail GET still returns the old payload. Treating that first successful GET as fresh caused APWG-style failures where OmInsights showed `sync_status=no_changes` even though the public court site had newer rows.

The fix is a freshness evaluator under:

```text
om-insights-business-service/services/verticals/legal/providers/ecourts_india/freshness.py
```

The evaluator is Legal-owned provider interpretation. It is not CE/MCP logic, and it is not Angular logic.

## Runtime Flow

```mermaid
flowchart TD
    A["Lawyer imports or checks CNR"] --> B["BS requests eCourts refresh"]
    B --> C{"Provider returns full Case Detail?"}
    C -- "yes" --> J["Normalize as a post-refresh observation"]
    C -- "queued ack" --> E["Store refresh-request snapshot"]
    E --> F["Poll Case Detail with same refresh snapshot"]
    F --> J
    J --> G{"Freshness proven?"}
    G -- "dateModified advanced" --> D["Save or diff as refreshed Case Detail"]
    G -- "source view changed" --> D
    G -- "first import stable observations" --> D
    G -- "not proven yet" --> H["Keep saved matter visible; save disabled for import"]
    H --> F
    G -- "timeout" --> I["Safe public status: court record is still updating"]
```

## Storage Contract

No new Mongo collection exists.

Refresh observations live on `vertical_legal_court_snapshots.provider_transport.provider_freshness` and are capped. The snapshot keeps support-ready metadata:

- refresh requested timestamp
- baseline and observed `dateModified`
- baseline and observed raw/source hashes
- detail request IDs
- poll attempts
- elapsed seconds
- freshness decision and reason
- first/latest observed timestamps and hashes
- stable observation count for first-import settlement

Import preview snapshots use `provider_transport.import_freshness == "source_settled"`.
Older wording such as `refreshed_case_detail` means the provider returned Case
Detail, not that first-import source settlement has been proven.
Raw snapshot retention is not import freshness. A source-settled preview can be
reused only inside the active import window; after that, a new CNR import must
start a fresh provider refresh even if the old raw snapshot is still retained.

`provider_data_modified_at` is now promoted into `LegalCourtRecordFacts` and persisted on `vertical_legal_matters`. It is freshness evidence, not material court content, so source-view and summary hashes continue to treat it as volatile.

## UI Contract

Angular never decides provider freshness. It renders Business Service state:

- Import Save stays disabled while refresh status is `refreshing` or `observed_case_detail`.
- Existing matter detail keeps showing the saved matter while refresh is pending.
- A normal provider settlement window must not show yellow hazard copy.
- `no_changes` is shown only after BS has proven freshness.
- Pending import refresh state is resumable by CNR/refresh snapshot id through
  session-scoped UI cache plus Business Service idempotency.
- Retry pacing is owned by BS and uses the latest provider observation time,
  not only the original refresh-request timestamp. Multiple tabs or repeated
  Check now clicks must not bypass provider backoff.

User-facing copy should be calm:

```text
Court record is still updating. The saved court record is still shown.
```

Internal diagnostics such as request IDs, source hashes, provider reasons, and parser details stay in snapshots and structured logs.

## Provider Reality

Compact hearing rows are normal. Missing rich `businessOnDateEntries` is not a freshness failure.

Applications/IAs may carry the procedural story when hearing rows are compact. Corpus analysis can improve normalization, but it cannot justify court-type heuristics or UI explanation panels without repeated evidence and user need.

Search results and cause lists are supplemental. They are not import truth and do not replace refreshed Case Detail.

## 30-Day Corpus Loop

Every 30 days, or after enough real imports:

1. Export raw payload corpus.
2. Count presence by source family: hearing history, rich business rows, orders, order markdown, applications, notices, processes, listing dates.
3. Review refresh timeout and unverified-detail rates from `provider_freshness` logs.
4. Compare support escalations by provider request ID.
5. Promote normalized fields only when repeated, source-backed, and used by BS/UI.
6. Do not add court-type heuristics or UI explanation panels unless real users report confusion.

## Regression Checklist

- A successful post-refresh GET with old or equal `dateModified` stays `refreshing`.
- A first-import immediate Case Detail with no saved baseline stays `observed_case_detail`.
- A source-settled first-import preview is the only saveable import preview.
- Repeating the same CNR import while refresh is pending reuses the active refresh snapshot.
- A post-refresh GET with advanced `dateModified` can be saved or diffed.
- A post-refresh GET with missing `dateModified` can be saved only if the source-view hash changed.
- Repeated first-import refreshes inside the 600-second window continue the same refresh snapshot.
- Old source-settled previews outside the active import window are not reused as fresh imports.
- Retry-before checks after `observed_case_detail` preserve the observed state and do not call the provider again.
- `last_synced_at` is updated only for proven fresh checks.
- Import confirmation rejects refresh-request snapshots and unproven preview snapshots.
- Order text/OCR settlement does not create first-import stale-source UX.
