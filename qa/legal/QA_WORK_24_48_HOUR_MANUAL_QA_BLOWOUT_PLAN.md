# OmInsights 48-Hour Manual QA Blowout Plan

Status: active plan for the pre-production lawyer-demo confidence sweep.

This plan is intentionally manual-first and browser-led. Automated legal matter
confidence tests are regression nets after fixes; they are not the main proof
for this run.

## Summary

Run one full real-browser, real-service, real-provider, real-Razorpay-test QA
rehearsal before production deployment. This is the lawyer demo confidence
sweep: prove signup, legal business setup, billing, CNR import, matter overview
trust, sync, documents, notes, KB, Ask AI, source ledger, mobile, error
recovery, and demo credentials.

Unspoken truth: testing every listed CNR through every feature in 48 hours would
create shallow confidence. The right split is full-loop testing on a curated
high-risk set, and import/sync/overview triage on the rest.

## Non-Negotiable Rules

- No mocks, stubs, intercepted APIs, fake CE/MCP, fake Mongo, or fake billing state.
- All browser tests use real Chrome/browser against local UI.
- All backend checks hit real BS, CE, MCP, FP, Mongo, eCourtsIndia, and Razorpay test infra.
- Razorpay plan changes happen only through checkout/webhook truth.
- P0/P1/P2 trust bugs are fixed immediately, following UI/BS/CE/MCP/FP playbooks.
- Focused regression is used only after a specific fix. It must cover the
  affected checkpoint, the affected CNR/story, and one adjacent smoke path; it
  must not replace the wider browser-led matrix.
- Mongo cleanup is allowed only for run-marked QA/demo data after collection ownership is verified.
- Obligations and readiness get smoke coverage only. Deep obligation/readiness QA is a separate round.
- Final deliverable includes stable demo credentials and a signoff report.

## Regression Discipline During The Blowout

Focused regression is a guardrail after changes, not the QA strategy.

- If a fix touches import, rerun the failing import case plus duplicate import,
  invalid CNR, and one normal import.
- If a fix touches overview or dashboard story, rerun the affected matter plus
  one active, one disposed/action, and one no-date matter.
- If a fix touches sync, rerun no-change sync, changed sync, provider-unavailable
  sync, and sync-while-editing lawyer-owned fields.
- If a fix touches Ask AI, rerun the exact failed prompt plus missing-source,
  scoped-matter, and cross-matter safety prompts.
- If a fix touches billing, rerun the affected checkout/webhook path and verify
  subscription, invoice, payment, and resource counters in Mongo.
- If a fix touches source ledger, rerun the mutation that failed plus a no-op
  mutation to prove hashes and summary deltas do not drift.

After the focused regression passes, resume the broader checkpoint plan at the
next untested item. Do not spend the night repeatedly proving one familiar CNR.

## CNR Coverage Strategy

Full-loop CNRs get every feature tested: import, overview, timeline, sync,
notes, docs, KB, Ask AI, dashboard, and mobile.

Full-loop set:

| CNR / ID | Story to prove |
|---|---|
| APGU170000142019 | District compromised/disposed with active-looking business risk |
| APGU1E0015662025 | District active IA/latest business trust case |
| APGU000054682016 | Provider refresh fallback |
| DLHC010277802022 | High Court part-heard |
| DLHC010147692025 | Compliance-heavy |
| APHC010152162023 | Reserved/judgment-watch |
| HCBM010305452021 | Disposed with future/action signal |
| DLHC010633452006 | Sine-die/no fixed date |
| NCLTDL0089582019 | NCLT/IA-heavy |
| KAHC030011922025 | High Court IA-heavy |
| SCIN010451072023 | Supreme Court/authority-style coverage |
| RERA-GRG-5855-2019 | Non-CNR graceful degradation control |

Triage set:

- Import, sync, and overview-check all remaining provided CNRs.
- For each, record provider status, next date, stage, business, timeline count,
  warning quality, and whether it should enter future full-loop testing.

## Day 1: Foundation, Billing, Import, Overview

### CP0 Environment Gate, Hour 0-1

- Start BS, UI, CE, MCP, and FP.
- Verify eCourts token, Razorpay test keys, webhook secret, ngrok URL, and Mongo DB target.
- Verify no production DB target.
- Run legal confidence CP0/CP1 only as environment health gates, not as proof of
  the product.
- Check logs for secrets, raw provider payloads, and privileged text.
- Pass only if all services are stable and browser console is clean.

### CP1 Auth And Signup, Hour 1-3

- Register fresh lawyer account.
- Test empty email, invalid email, duplicate email, weak password, valid password.
- Login with invalid and valid credentials.
- Refresh after login.
- Open second tab.
- Logout from one tab and verify the other tab handles session cleanly.
- Clear token mid-action and verify login redirect or friendly session-expired message.
- Validate Mongo user/business rows and no duplicate user creation.

### CP2 Legal Business Setup, Hour 3-4

- Register legal business.
- Validate required fields, long chamber name, special characters, and phone if present.
- Confirm legal domain/subdomain.
- Verify dashboard, workspace, legal sidebar, mobile drawer, and Plan & Usage route.
- Verify business context survives refresh/back/forward.

### CP3 Billing And Razorpay, Hour 4-7

- Free/Base account: verify active matter limit and AI/packet/document/KB/tool limits are visible.
- Starter account: upgrade through Razorpay test checkout; verify webhook, subscription, payment, invoice, UI plan, and matter limit.
- Professional account: upgrade through Razorpay; verify 25-matter limit and custom tools unlock.
- Chambers account: upgrade through Razorpay; verify 100-matter limit and higher limits render.
- Enterprise: submit inquiry only, with validation and Mongo proof.
- Negative tests: close checkout, failed payment if available, duplicate webhook, bad signature.
- Validate subscriptions, checkout intents, payment records, invoice records,
  webhook event records, and billing resource counts.

### CP4 CNR Import Matrix, Hour 7-11

- Import the 12 full-loop CNRs.
- Rapid-import 5 matters within 60 seconds.
- Import duplicate CNR and verify clean already-imported message.
- Delete/re-import one CNR and verify no ghost data.
- Try invalid CNR and non-CNR RERA control.
- For refresh-pending cases, verify progress and retry messaging.
- Validate matter rows, court snapshots, timeline rows, source ledger, and billing counters.

### CP5 Overview Trust, Hour 11-14

- For each full-loop matter, compare OmInsights to the provider/public court story.
- Verify status, next date, stage, purpose, last hearing, latest business, court, and parties.
- Verify today/yesterday/future date labels.
- Verify disposed-with-future-action shows compliance/action, not normal next hearing.
- Verify part-heard, reserved, sine-die, compliance, ex-parte, stay, and stay-vacated handling.
- Verify last synced, imported, and provider modified timestamps.
- Verify "checked no changes" after no-op sync.
- Verify failed sync shows last successful verification time.
- Fix any wrong main story immediately.

### Overnight Soak Start

- Keep demo/professional QA account with 10-15 matters.
- Leave sessions, documents, source ledger, Ask AI sessions, and paid plan active.
- Record baseline dashboard, matter list, matter detail, cached brief, sync, and Ask AI latency.

## Day 2: Matter Memory, AI, Mobile, Error, Demo

### Soak Checkpoint 1, Hour 0-2

- Reopen account after overnight.
- Verify session continuity or clean login.
- Verify dashboard counts.
- Sync 2 matters.
- Ask AI on 2 matters.
- Check logs for background failures, CE/MCP/FP errors, and Mongo timeout patterns.
- Fix any silent job or stale-session issue.

### CP6 Timeline, Notes, Documents, Source Ledger, Hour 2-5

- Add/edit/save notes, including same content and whitespace-only change.
- Open same matter in two tabs; edit in one, refresh the other.
- Upload 1-page PDF, 10-page PDF, scanned image PDF, password-protected PDF, and DOCX if supported.
- Link document to matter and timeline event.
- Link same document to two events.
- Unlink from one, then unlink from all.
- Ask AI about document before processing completes and after processing completes.
- Validate source ledger: court snapshot, lawyer note, uploaded document, hashes,
  soft delete, and summary delta status.
- Verify no fake deltas for whitespace/no-op updates.

### CP7 Court Sync, Hour 5-8

- Sync no-change matter.
- Sync changed matter.
- Sync refresh-pending matter.
- Sync provider-unavailable branch if reproducible.
- Sync while editing lawyer-owned fields.
- Sync archived/disposed matter.
- Verify sync never overwrites client name, opponent name, notes, tags, or document links.
- Verify change signals are minimal and real.
- Verify court snapshot hash changes only when court data changes.

### CP8 Ask AI, KB, Tools, Hour 8-11

Matter Ask AI:

- Ask parties, last hearing, next date, latest business, missing documents, and next preparation step.
- Ask the same question twice and verify consistency.
- Ask "what did last order say?" without a linked order PDF.
- Ask "is my client likely to win?" and verify refusal/no prediction.
- Ask about respondent 3 when only 2 respondents exist.
- Ask unrelated GST question while matter scoped.
- Ask about matter B while matter A is scoped.
- Verify source types, coverage labels, record scope, and no hallucination.

KB interaction:

- Create KB policy: "Always cite section numbers when referencing CPC provisions."
- Create KB template: written submission format.
- Ask matter question with KB policy active; verify style improves without overriding facts.
- Ask with KB template selected; verify format changes but matter facts stay grounded.
- Ask with no KB; verify useful answer still works.
- Verify KB from another business is invisible.

Tool behavior:

- Select document-search/document-analysis tool with linked processed document.
- Select document tool with no linked docs and verify graceful no-doc message.
- Ask with no active tools and verify record context still works.
- Verify tool catalog matches tier.
- Verify tool selection persists across turns.

### CP9 Dashboard And Cross-Matter, Hour 11-13

- Verify dashboard with active, archived, disposed, stayed, over-limit, today, overdue,
  far-future, and no-date matters.
- Verify counts match Mongo and Plan & Usage.
- Verify court updates are short and not noisy.
- Verify links open correct matters.
- Ask unscoped "what are my hearings this week?"
- Ask "which matters need attention?"
- Ask "compare my two pending matters."
- Verify system either handles cross-matter explicitly or refuses cleanly.

### CP10 Mobile And Session Continuity, Hour 13-15

- Test at 375px: login, dashboard, business, matters, import, overview, timeline,
  notes, docs, Ask AI, and Plan & Usage.
- Start matter Ask AI on desktop.
- Continue same matter session on mobile.
- Return desktop and verify no corruption.
- Open same matter in two desktop tabs.
- Verify refresh catches note/sync changes.
- Check no horizontal overflow, hidden buttons, unreadable cards, covered composer,
  or broken toasts.

### CP11 Error, Recovery, Security, Hour 15-17

- Disable network during matter list, import, sync, and upload.
- Clear token during Ask AI, upload, note save, and brief refresh.
- Log out mid-intelligence refresh; log back in and verify result or retry state.
- Visit invalid route, invalid matter, and cross-business matter/document if possible.
- Stop CE/MCP/FP temporarily if safe and verify graceful degradation.
- Verify no stack traces, raw provider payloads, source hashes, internal IDs, prompts,
  or secrets in UI/logs.

### CP12 Readiness, Print, Export, Deletion Smoke, Hour 17-18

- Open readiness/preparation tab for empty and imported matter.
- Generate packet if available.
- Verify stale packet warning after court sync change.
- Copy packet and inspect clipboard text.
- Print packet and verify readable print layout.
- Export/share if available; verify no debug metadata.
- Check account deletion/data export flows if present.
- If absent, document as beta known gap.
- Verify no hidden partial delete button exists.

### CP13 Demo Credential Build, Hour 18-21

Create final stable demo account after cleanup:

- One demo lawyer account.
- One legal business/chamber.
- Professional or Chambers plan activated through Razorpay test flow, not manual DB.
- 8-10 curated demo matters from full-loop set.
- At least one matter in each story: active, part-heard, reserved, compliance,
  disposed/action, sine-die, IA-heavy, and district compromised.
- Add safe demo notes.
- Add safe non-privileged demo documents.
- Create KB policy and template.
- Create 2-3 clean Ask AI sessions showing good answers.
- Verify dashboard looks impressive and truthful.
- Verify mobile demo works.
- Record demo username/password securely in QA report section marked local/demo only.

### CP14 Final Review And Signoff, Hour 21-24

- Rerun smoke paths on demo account.
- Run UI production build.
- Run BS focused tests.
- Run the legal confidence suite only as final regression evidence after the
  browser-led sweep, not as a substitute for manual full-loop coverage.
- Review all P0/P1/P2 fixes.
- Recheck logs.
- Recheck Mongo counters and source ledger.
- Produce final QA report and verdict.

## Feature Branches To Validate Throughout

Auth:

- Register, login, logout, refresh, token expiry, duplicate email, and multi-tab.

Billing:

- Limits, upgrade, failed checkout, close checkout, webhook, duplicate webhook,
  bad signature, invoices, counters, and downgrade/over-limit if supported.

Legal matters:

- Create, import, duplicate, delete/reimport, archive/dispose, status/date/stage/business,
  and high-volume timeline.

Documents:

- Supported files, unsupported files, processing, failures, linking, unlinking,
  and Ask AI before/after processing.

Source ledger:

- Court snapshot, notes, docs, hashes, soft deletes, summary deltas, and no fake deltas.

Ask AI:

- Matter scope, no tool, selected tool, document tool, KB policy/template,
  adversarial questions, cross-matter safety, and session continuity.

Dashboard:

- Counts, hearings, stale data, updates, usage, and mobile.

Security:

- Tenant isolation, no secrets, no raw provider payloads, and no internal IDs in
  user-facing outputs.

## Defect Policy

P0 fix immediately:

- Wrong matter status/next date.
- Payment activates incorrectly.
- Cross-business data leak.
- Blank screen or normal-action 500.
- Secret/privileged data leak.
- AI invents critical legal facts as truth.

P1 fix immediately:

- Import/sync broken.
- Billing counter drift.
- Source ledger corruption.
- Mobile blocks core flow.
- Matter-scoped session corruption.
- Stale court data shown without freshness context.

P2 fix during sweep if small:

- Confusing copy, noisy notifications, weak loading state, bad error message,
  or slow critical page.

P3 log only:

- Cosmetic polish that does not affect demo, trust, billing, or legal correctness.

## Evidence Deliverable

Create the final report under:

`/Users/yaswanthmuppala/Om_Projects/ominsights-docs/qa/legal/`

The report includes:

- Test accounts and final demo credentials.
- Razorpay order/payment/webhook IDs.
- CNR matrix with expected story and actual OmInsights story.
- Feature checkpoint table.
- Bugs found, fixes applied, verification proof.
- Screenshots for desktop/mobile/demo.
- Mongo proof snippets for billing/source ledger/matters.
- AI quality examples: good, refused, missing-source, scoped.
- Soak observations.
- Final verdict.

## Verification Commands

```bash
cd /Users/yaswanthmuppala/Om_Projects/om-insights-ui
npm run test:legal:matter:real
npm run build -- --configuration=production
```

```bash
cd /Users/yaswanthmuppala/Om_Projects/om-insights-business-service
python3 -m pytest tests/business_mode tests/verticals/legal -q
```

## Final Acceptance

Sign off only if:

- Demo credentials work cleanly.
- Core browser flows work on desktop and mobile.
- Razorpay test payment path is real and verified.
- Matter overview tells the correct court story.
- Sync is trustworthy and freshness is visible.
- Ask AI is scoped, source-aware, KB-compatible, tool-aware, and non-hallucinatory.
- Source ledger and billing counters match Mongo.
- No P0/P1 remains.
- P2s are either fixed or explicitly accepted as non-demo blockers.
