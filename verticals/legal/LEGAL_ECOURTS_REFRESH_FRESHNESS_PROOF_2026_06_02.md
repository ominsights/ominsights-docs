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

`provider_data_modified_at` is now promoted into `LegalCourtRecordFacts` and persisted on `vertical_legal_matters`. It is freshness evidence, not material court content, so source-view and summary hashes continue to treat it as volatile.

## UI Contract

Angular never decides provider freshness. It renders Business Service state:

- Import Save stays disabled while refresh status is `refreshing`.
- Existing matter detail keeps showing the saved matter while refresh is pending.
- A normal provider settlement window must not show yellow hazard copy.
- `no_changes` is shown only after BS has proven freshness.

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
- A post-refresh GET with advanced `dateModified` can be saved or diffed.
- A post-refresh GET with missing `dateModified` can be saved only if the source-view hash changed.
- Repeated existing-matter refreshes inside the 300-second window continue the same refresh snapshot.
- `last_synced_at` is updated only for proven fresh checks.
- Import confirmation rejects refresh-request snapshots and unproven preview snapshots.
- Order text/OCR settlement does not create first-import stale-source UX.
