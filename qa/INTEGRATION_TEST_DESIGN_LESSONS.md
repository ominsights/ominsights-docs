# Integration Test Design Lessons

This note preserves the useful lessons from older QA reports without carrying
forward their CP labels, direct-CE-first assumptions, raw evidence dumps, or
"production-ready" claims. Use it when designing the next integration layer.

## Harness Principles

- Start with a small matrix that follows the real product path: UI to Business
  Service to Context Engine to MCP or File Processing, then storage sinks.
- Add a validate-only or dry-run mode before any test writes MongoDB rows,
  Redis keys, object storage, file-processing jobs, provider calls, or LLM calls.
- Capture an environment snapshot for every run: auth mode, cache mode,
  provider and model, embedding dimension, vector index, service health, feature
  flags, and relevant timeouts.
- Redact tokens, API keys, raw document chunks, prompt text, provider secrets,
  and large response bodies by default.
- Keep request IDs short enough for provider and model limits. Put longer trace
  context in metadata or test reports.
- Assert current response fields, not historical wording. Examples: scope,
  source refs, evidence plan status, active context, tool execution metadata,
  persistence outcome, and trace/request IDs.
- Store generated screenshots, raw responses, PDFs, and logs outside active docs.
  Commit only compact summaries and exact reproduction commands.

## Tenant, Scope, And Session Trust

- Prove there is no cross-business, cross-user, cross-session, cross-document, or
  cross-tab contamination on query, cache, session hydration, and history writes.
- Explicit empty scope, unresolved document scope, and wrong-business document
  scope must fail closed. They must not broaden into workspace search.
- Backend truth wins over browser cache. Terminal 404 or 410 session outcomes
  evict local state, while network or 5xx failures may use scoped fallback.
- Sticky context should be visible and user-controlled. Follow-ups can keep scope
  until clear or replace, but the UI must not silently mutate what the user sees.
- Delete is terminal. An answer that finishes after a chat or record is deleted
  must not resurrect the deleted object.

## Ask AI, CE, And MCP

- Test selected tools versus executed tools. A tool being visible in the catalog
  is not proof it executed with the trusted scope.
- Check source and citation propagation from MCP result to CE prompt-safe output
  to BS response to UI display.
- Cache tests must cover exact hits, bypasses, semantic hits when enabled, and
  isolation by business, user, session, document, record scope, KB, and tool set.
- Provider retry, timeout, and latency behavior must surface as structured
  warnings or typed failures. Silent slow paths destroy trust.
- Vector and hybrid-search metrics should be captured in durable execution
  records or run summaries, not only in logs.
- MCP seed data, catalog metadata, cache invalidation, and runtime transport must
  match live behavior. Local changes to MCP may require restart or reconnect
  proof before CE can see the new tool contract.
- LLM output shape drift is normal. Integration tests should prove schema
  recovery, defaulting, and field dropping without accepting invented legal
  conclusions.

## File Processing

- Route success is not enough. Prove document status transitions, extracted text,
  chunks, embeddings, index writes, and Business Service document visibility.
- Async sink verification matters more than wired code paths. The expected
  collection or index must contain the result before a job is called complete.
- Reprocessing, delete/reimport, duplicate filename, failed parse, empty parse,
  password-protected file, and oversized file cases need explicit checks.
- Upload token refresh should preserve the selected file and user intent instead
  of forcing the lawyer to start again.

## Legal Provider And Legal UI Trust

- eCourts and related providers can omit fields, return placeholders, or drift
  response shape. UI should show unavailable or unknown states, not invented
  certainty.
- Terminal status normalization must handle disposed matters and stay-negation
  cases such as "stay vacated" or "stay rejected" without showing stale active
  next dates.
- CNR import tests should cover preview, confirm, fetch-only, reimport, dedupe,
  delete/reimport, provider unavailable, and missing-provider-field states.
- Timeline note edits must be exact-set updates where the user expects replace,
  not append forever. Editing an old note must not regress next listing dates.
- Source-ledger updates from document links should become queryable truth
  immediately, and no-op source updates should not churn timestamps.
- Readiness and intelligence displays must remain source-backed. Do not expose
  internal IDs, stale provider facts, unsourced risk flags, or hidden AI
  conclusions as lawyer-facing truth.
- Legal AI tests should include stale-base messages, no-delta reruns,
  idempotency, nullable provider citations, and refusal of unsupported win
  prediction or unrelated-matter answers.
- Summary or enrichment tests must prove stable sections stay byte-identical when
  new documents, notes, or court refreshes do not create lawyer-visible deltas.
- Court refresh source ledgers must distinguish provider snapshot churn from
  matter-state changes that are eligible to trigger new AI summaries.
- Duplicate CNR confirm, bad CNR preview, prompt-injection notes, secret scans,
  and Mongo sink correlation are high-value legal workflow branches.

## Browser And Operational Recovery

- Cover same-login use across two tabs and two browsers: session switching,
  in-flight answers, rename/delete during query, focus refresh, and reload.
- Cover CE down, MCP down, File Processing down, provider unavailable, auth
  refresh, expired refresh token, mid-flight token expiry, and route recovery.
- Mobile and narrow viewports need real interaction checks for drawers, modals,
  long legal names, date chips, action menus, and overflow.
- Payment, Razorpay, webhook, and AWS production smoke tests are expensive and
  should be explicit release gates, not default integration runs.

## What Not To Carry Forward

- Do not reuse old CP5, CP6, CP7, CP8, or 48-hour checkpoint labels as current
  product structure.
- Do not build the next integration suite around direct CE calls as the primary
  path. Direct service probes are allowed only when they prove a bounded internal
  contract.
- Do not keep raw screenshots, JSON dumps, PDFs, or provider payloads in active
  docs.
- Do not copy historical "production-ready" verdicts. Every readiness claim must
  state exactly which layer was verified and which layer was not.

## Next Integration Design Checklist

- Define the product boundary and owner service before writing tests.
- Name the live dependencies, expected cost, and cleanup strategy.
- Choose deterministic fixtures with current provider shapes.
- List the exact storage sinks that prove completion.
- Define pass/fail assertions before running LLM or provider calls.
- Keep the matrix small first, then expand only after failures are understood.
- Produce one concise report per run, then fold durable lessons back here or into
  the relevant playbook.
