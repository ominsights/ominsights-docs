# Mental Model: Building Legal Matter Readiness for Indian Solo/Small Firm Lawyers

A techie's guide to understanding the product from the lawyer's shoes.

Last updated: 2026-05-10

---

## The World You're Entering

Imagine you're Advocate Ramesh Sharma. 42 years old. Solo practice in Hyderabad. 85 active matters across district courts, High Court, consumer forums, and NCLT. You have one junior associate and a clerk.

Your Monday morning looks like this:

```
6:30 AM  — Open eCourts on phone. Check if any next dates changed.
           Site is slow. CAPTCHA. Check 8-10 matters manually.
7:00 AM  — WhatsApp from junior: "Sir, the Reddy matter order was uploaded."
           Open eCourts again. Download PDF. Read 4-page order.
           Court directed reply filing by 15th. Note it in diary.
7:30 AM  — Check cause list for tomorrow. 3 matters listed.
           For each: What happened last time? What did court direct?
           Open WhatsApp. Search old messages. Open local folder.
           Find the order PDF from 2 months ago. Re-read it.
8:00 AM  — Client calls: "What happened in my case?"
           You don't remember. Check diary. Check eCourts.
           Give a vague update. Promise to call back.
8:30 AM  — Realize you missed a compliance deadline from 3 weeks ago.
           The court had directed filing an affidavit. You forgot.
           Now you need to file a condonation application.
```

**This is not a bad lawyer. This is a normal lawyer.** 85 matters × multiple hearings × court directions × documents × client updates = impossible to track manually.

---

## The Pain Stack (Ranked by Frequency × Anxiety)

```
┌─────────────────────────────────────────────────────────────┐
│  1. "What did the court direct last time?"                  │  ← Every hearing
│     Source: order PDF, hearing notes, memory, WhatsApp      │
├─────────────────────────────────────────────────────────────┤
│  2. "Did anything change since I last checked?"             │  ← Every few days
│     Source: eCourts portal, cause list, junior's WhatsApp   │
├─────────────────────────────────────────────────────────────┤
│  3. "Have I complied with all pending directions?"          │  ← Before every hearing
│     Source: diary, memory, filed documents, client calls    │
├─────────────────────────────────────────────────────────────┤
│  4. "What documents do I need for tomorrow?"                │  ← Night before hearing
│     Source: last order, pleadings, evidence list, memory    │
├─────────────────────────────────────────────────────────────┤
│  5. "What should I tell the client?"                        │  ← After every hearing
│     Source: what happened today, what's next, what's risky  │
└─────────────────────────────────────────────────────────────┘
```

Notice: **none of these are "research a legal question" or "draft a document."** Those are important but intermittent. The daily pain is operational memory across active matters.

---

## The Mental Model: Three Layers

Think of the product as three layers stacked on each other:

```
┌─────────────────────────────────────────────────────────────┐
│                                                             │
│   Layer 3: INTELLIGENCE                                     │
│   "What should I worry about before tomorrow?"              │
│                                                             │
│   → Readiness packet                                        │
│   → Risk signals                                            │
│   → Missing document warnings                               │
│   → Unproven obligation alerts                              │
│                                                             │
│   WHO CONSUMES: Senior counsel (before hearing)             │
│   FREQUENCY: Weekly / before each hearing                   │
│                                                             │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│   Layer 2: OPERATIONAL MEMORY                               │
│   "What happened, what's pending, what's proven?"           │
│                                                             │
│   → Reviewed obligations (task list)                        │
│   → Linked proof documents                                  │
│   → Post-hearing notes                                      │
│   → Document roles                                          │
│   → Change signals                                          │
│                                                             │
│   WHO PRODUCES: Junior / clerk (daily maintenance)          │
│   FREQUENCY: After every hearing, every document upload     │
│                                                             │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│   Layer 1: COURT TRUTH                                      │
│   "What does the court record say right now?"               │
│                                                             │
│   → CNR import (parties, court, status, dates)              │
│   → Timeline (hearing history)                              │
│   → Orders (metadata from eCourts)                          │
│   → Refresh / change detection                              │
│                                                             │
│   WHO TRIGGERS: Anyone (paste CNR, click refresh)           │
│   FREQUENCY: On import, manual refresh before hearing       │
│                                                             │
└─────────────────────────────────────────────────────────────┘
```

**Key insight:** Layer 1 is commodity (anyone with eCourts API access can do it). Layer 2 is where the moat starts (private reviewed data). Layer 3 is where the moat compounds (intelligence over private data that no competitor can replicate).

---

## The Compounding Loop (Why It Becomes a Moat)

```
                    ┌──────────────────┐
                    │   Paste CNR      │
                    │   (30 seconds)   │
                    └────────┬─────────┘
                             │
                             ▼
                    ┌──────────────────┐
                    │  Court data      │  ← Layer 1: Free, commodity
                    │  imported        │
                    └────────┬─────────┘
                             │
              ┌──────────────┼──────────────┐
              │              │              │
              ▼              ▼              ▼
     ┌────────────┐  ┌────────────┐  ┌────────────┐
     │ Link docs  │  │ Review     │  │ Add hearing│  ← Layer 2: Private
     │ + roles    │  │ obligations│  │ notes      │     reviewed data
     └─────┬──────┘  └─────┬──────┘  └─────┬──────┘
           │                │                │
           └────────────────┼────────────────┘
                            │
                            ▼
                   ┌─────────────────┐
                   │ READINESS PACKET │  ← Layer 3: Intelligence
                   │ before hearing   │     over private data
                   └────────┬────────┘
                            │
                            ▼
              ┌─────────────────────────┐
              │  Hearing happens.       │
              │  New order. New notes.  │
              │  Refresh. New signals.  │
              └─────────────┬───────────┘
                            │
                            ▼
                   (Loop repeats)
                   Each cycle adds more
                   reviewed private data.
                   Switching cost grows.
```

**After 6 months:** The system holds 50+ matters × 5+ hearings each × reviewed obligations × linked proof × change history. That's the lawyer's entire operational memory. Rebuilding it elsewhere takes weeks of manual work.

---

## The Two Users, One Product Problem

```
┌─────────────────────────────────────────────────────────────┐
│                                                             │
│   SENIOR COUNSEL (Ramesh Sir)                               │
│                                                             │
│   Cares about:                                              │
│   • "What's risky before tomorrow's hearing?"               │
│   • "Did we comply with all directions?"                    │
│   • "What should I tell the client?"                        │
│                                                             │
│   Willing to pay: Yes (₹1,500/month if it catches risk)    │
│   Daily usage: Low (checks before hearings)                 │
│   Decision maker: Yes                                       │
│   Data entry: No ("that's what junior is for")              │
│                                                             │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│   JUNIOR / CLERK (Priya / Raju)                             │
│                                                             │
│   Cares about:                                              │
│   • "What tasks are pending for which matters?"             │
│   • "Which documents need to be filed/uploaded?"            │
│   • "Did I miss anything Sir asked for?"                    │
│                                                             │
│   Willing to pay: No (not their budget)                     │
│   Daily usage: High (maintains all matters)                 │
│   Decision maker: No                                        │
│   Data entry: Yes (this IS their job)                       │
│                                                             │
└─────────────────────────────────────────────────────────────┘
```

**The product design challenge:**

The senior pays and decides. The junior uses daily. If the junior's experience feels like "extra work for an AI system," they'll resist. If it feels like "my task list is now visible and I can prove I did my work," they'll adopt.

**Frame it as:**
- For senior: "Your smart court clerk that already checked everything."
- For junior: "Your task tracker that shows what's pending and proves what's done."

---

## The Trust Equation

Lawyers are trained skeptics. They verify everything. AI confidence without proof is worse than no AI at all.

```
                    TRUST
                      =
        Source Inspection × Visible Uncertainty
        ─────────────────────────────────────────
         Hallucination Risk × Completeness Claims


High trust:
  "3 obligations found from Order dated 12-Mar (pages 2-3).
   Page 4 had low extraction confidence. Review manually.
   Source: [view order excerpt]"

Low trust:
  "Here are all the obligations from this order:
   1. File reply by 15th
   2. Serve notice to respondent
   3. Submit documents"

Zero trust (product is dead):
  "Based on my analysis, you have complied with all
   court directions. You are ready for the hearing."
```

**The golden rule:** The product should feel like a careful junior associate who says "Sir, I found these three things, but I couldn't read page 4 clearly — please check" rather than a confident AI that says "everything is handled."

---

## What "Moat" Actually Means Here

```
TIME →

Month 0          Month 3              Month 6              Month 12
─────────────────────────────────────────────────────────────────────

NO MOAT          NARROW MOAT          REAL MOAT            DEEP MOAT

Anyone can        50+ reviewed         Firm-level           Institutional
import CNR        obligations.         patterns.            memory.
and show          10+ packets          KB playbooks.        Cross-matter
court data.       generated.           Cross-matter         pattern
                  Switching =          memory.              recognition.
                  rebuild weeks        Switching =          Switching =
                  of review            rebuild months       impossible
                  decisions.           of firm knowledge.   without loss.
```

**The moat is NOT:**
- Having eCourts API access (commodity)
- AI summaries (any LLM can do this)
- A pretty UI (easily copied)
- More features (competitors have more)

**The moat IS:**
- The reviewed obligation history across 50+ matters
- The proof-document links that prove compliance
- The change signals that caught missed deadlines
- The hearing notes that are fresher than eCourts
- The firm's accumulated matter memory

---

## The Three Ways This Dies

```
┌─────────────────────────────────────────────────────────────┐
│                                                             │
│   DEATH 1: Cold Start                                       │
│                                                             │
│   Lawyer imports CNR. Sees a list of data.                  │
│   Thinks "okay, nice, but I still need to do everything    │
│   manually before this is useful."                          │
│   Never returns.                                            │
│                                                             │
│   FIX: Show one surprising insight on import itself.        │
│   "Next date in 3 days. 2 unreviewed directions."           │
│   Value before effort.                                      │
│                                                             │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│   DEATH 2: Junior Revolt                                    │
│                                                             │
│   Senior says "use this tool." Junior opens it.             │
│   Sees: "Review these AI extractions."                      │
│   Thinks: "Great, more work. For what?"                     │
│   Does minimum. Data quality drops. Packets become          │
│   useless. Senior blames tool. Churn.                       │
│                                                             │
│   FIX: Junior sees a task list, not a review queue.         │
│   "3 pending items for Reddy matter. 1 document to file."  │
│   Their existing work, made visible.                        │
│                                                             │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│   DEATH 3: One Bad Miss                                     │
│                                                             │
│   Packet shows "ready for hearing." Lawyer trusts it.       │
│   But page 3 of the order was blurry. AI missed a          │
│   compliance deadline. Lawyer gets embarrassed in court.    │
│   Tells 10 colleagues: "Don't trust that tool."            │
│   Product is dead in that community.                        │
│                                                             │
│   FIX: Never claim completeness.                            │
│   "3 obligations found. Page 3 unreadable. Review order."   │
│   Show what you couldn't read, not just what you found.     │
│                                                             │
└─────────────────────────────────────────────────────────────┘
```

---

## The Product Voice

The product should sound like a careful, competent court clerk — not an AI assistant.

```
GOOD (court clerk voice):
  "Last checked 2 hours ago. No changes."
  "Court directed reply filing by 15-May. No proof document linked."
  "New order uploaded since your last visit. 2 possible directions found. Review needed."
  "Page 3 of Order dated 12-Mar had low readability. Manual review recommended."
  "Hearing happened today. eCourts not updated yet. Your note is the latest record."

BAD (AI assistant voice):
  "I've analyzed your case and here's what you need to do..."
  "Based on my understanding of the legal proceedings..."
  "I recommend filing the reply by the 15th..."
  "Your case is progressing well. Here's a summary..."

BAD (tech product voice):
  "3 action items synced from cloud."
  "AI-powered insights ready for review."
  "Your legal intelligence dashboard is updated."
```

---

## The Competitive Landscape (Simplified)

```
┌─────────────────────────────────────────────────────────────┐
│                                                             │
│   WHAT EVERYONE CLAIMS:                                     │
│   eCourts sync, AI briefs, hearing prep, alerts,           │
│   case management, client updates, drafting                 │
│                                                             │
│   CourtNetra, Nowlez, Vertex, NyayKavach, VakilDesk,       │
│   OpenKanoon, LegalFlow, Vaadhan, LawCentral...            │
│                                                             │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│   WHAT NOBODY OWNS YET:                                     │
│                                                             │
│   • Reviewed obligation lifecycle across hearings           │
│   • Proof-document linking with compliance tracking         │
│   • Source-linked readiness with visible uncertainty        │
│   • Private matter memory that compounds with use           │
│   • "What I couldn't read" alongside "what I found"         │
│                                                             │
│   This is the gap. Not features. Trust + memory.            │
│                                                             │
└─────────────────────────────────────────────────────────────┘
```

---

## The Build Sequence (As a Techie Would Think About It)

```
PHASE 0: Can I even get court data reliably?
         → Provider proof. Real CNRs. Error handling.
         → DONE ✓

PHASE 1: Can I turn a CNR into a useful matter record?
         → Import, normalize, show trust states.
         → DONE ✓

PRE-3:   Can I make the matter record richer without AI?
         → Refresh, document roles, proof links, hearing notes.
         → DONE ✓

PHASE 2.5: Can I charge money safely?
         → Plans, usage, payments, entitlements.
         → DONE (local/test mode) ✓

PHASE 2: Can AI extract obligations from order PDFs?
         → CE extraction with source refs and coverage confidence.
         → NEXT

PHASE 3: Can I produce a useful pre-hearing packet?
         → Deterministic first, AI-augmented second.
         → DETERMINISTIC DONE, AI NEXT

PHASE 4: Can the lawyer ask questions about their matter?
         → Matter-scoped Ask AI with source categories.
         → LATER

PHASE 5: Is it safe for real lawyer data?
         → Isolation, deletion, privacy, observability.
         → PARTIALLY DONE

PHASE 6: Will lawyers actually pay?
         → 5 lawyers, 50 matters, repeat use, payment signals.
         → THE REAL TEST
```

---

## The One Metric That Matters

Everything else is vanity. The one metric:

```
┌─────────────────────────────────────────────────────────────┐
│                                                             │
│   Do lawyers generate readiness packets                     │
│   before REAL hearings, MORE THAN ONCE?                     │
│                                                             │
│   YES → Moat is compounding. Keep building.                 │
│   NO  → It's a demo, not a business. Rethink.              │
│                                                             │
└─────────────────────────────────────────────────────────────┘
```

---

## Summary: The Techie's Cheat Sheet

| Question | Answer |
|----------|--------|
| What are we building? | A pre-hearing matter readiness system for Indian litigation lawyers |
| Who pays? | Senior counsel / firm owner (₹1,500/month) |
| Who uses daily? | Junior associate / clerk |
| What's the wedge? | "Know what changed, what's pending, what's missing before hearing" |
| What's commodity? | CNR import, court data display, AI summaries |
| What's the moat? | Reviewed obligation history + proof links + private matter memory |
| When does the moat start? | After 3 months of active use across 50+ matters |
| What kills it? | Cold start friction, junior revolt, one bad false negative |
| What proves PMF? | Lawyers generating packets before real hearings, repeatedly |
| What's the market? | 55M+ pending cases, 20L+ advocates, ~₹1,000Cr legal tech market growing 16%/yr |
| What's the competition? | Crowded on features, empty on reviewed matter memory |
| What's the honest status? | Iterate. Promising but unproven. Needs behavioral proof. |

---

## The Analogy

Think of it like this:

**Google Maps doesn't just show you the road. It remembers your commute, learns your patterns, and tells you "leave now, there's traffic on your usual route."**

OmInsights should not just show court data. It should remember the lawyer's matters, learn what they've reviewed, and say "this matter has unproven directions and the hearing is in 3 days."

The road data is commodity (anyone can get it). The personalized intelligence over your specific patterns is the moat.

Same here. Court data is commodity. Reviewed matter memory is the moat.


---

## Layer 1 Deep Dive: Court Truth (Hardened)

This section captures the complete engineering mental model for Layer 1 after hardening.

### What Layer 1 Is

Layer 1 is the **data import and storage foundation**. It turns a 16-character CNR number into a populated, source-linked, document-rich matter record — with zero AI involved.

```
INPUT: CNR Number (e.g., APHC010571632023)
       ↓
       ONE provider API call
       ↓
OUTPUT: Matter + Timeline + Orders + PDFs + Project + Change Signals
```

### The Three Architecture Decisions

```
┌─────────────────────────────────────────────────────────────┐
│                                                             │
│   DECISION #1: REPLAY ARCHITECTURE                          │
│                                                             │
│   Always store the raw provider JSON BEFORE normalizing.    │
│   90-day TTL. If the provider breaks your parser tomorrow,  │
│   you fix the adapter and replay — no data loss.            │
│                                                             │
│   Collection: vertical_legal_court_snapshots                   │
│   Status: LOCKED ✓                                          │
│                                                             │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│   DECISION #2: IDEMPOTENT PIPELINE                          │
│                                                             │
│   Import and Refresh are the SAME code path.                │
│   Normalize → hash → if exists skip, if new append,         │
│   if different update + fire change signal.                  │
│   One pipeline to maintain, not two.                        │
│                                                             │
│   Status: LOCKED ✓                                          │
│                                                             │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│   DECISION #3: ASYNC PDF DOWNLOAD                           │
│                                                             │
│   Confirm returns in <3 seconds (metadata only).            │
│   PDFs download in background (daemon threads local,        │
│   FIFO SQS + dedicated worker Lambda in production).        │
│   Failed downloads self-heal on next refresh.               │
│                                                             │
│   Status: LOCKED ✓                                          │
│                                                             │
└─────────────────────────────────────────────────────────────┘
```

### What One CNR Import Produces

```
┌─────────────────────────────────────────────────────────────┐
│                                                             │
│   MATTER RECORD                                             │
│   ├── title, parties, court, status, CNR, next_date         │
│   ├── trust_state: provider_verified                        │
│   ├── linked_project_id → auto-created project              │
│   └── import_snapshot_id → raw provider data                │
│                                                             │
│   PROJECT (auto-created: "{title} — {CNR}")                 │
│   ├── Order_2025-02-15.pdf  [auto-downloaded]               │
│   ├── Order_2025-03-05.pdf  [auto-downloaded]               │
│   ├── Final_Order_2025-03-08.pdf [auto-downloaded]          │
│   └── (lawyer uploads more here later)                      │
│                                                             │
│   TIMELINE (one row per hearing from history)               │
│   ├── 2025-02-15: Notice & Record → doc linked ✓           │
│   ├── 2025-03-05: Notice & Record → doc linked ✓           │
│   ├── 2025-03-08: Disposed → doc linked ✓                  │
│   ├── 2025-01-20: Arguments → no order available            │
│   └── ... (other hearings)                                  │
│                                                             │
│   ACTION LEDGER (obligation candidates from order metadata) │
│   ├── source_order_pdf_status: downloaded / unavailable     │
│   ├── source_order_document_id: doc_abc (when downloaded)   │
│   └── review_status: unreviewed (always starts here)        │
│                                                             │
│   CHANGE SIGNALS                                            │
│   ├── "Next date: 2025-06-15"                               │
│   └── "3 new orders available"                              │
│                                                             │
│   RAW SNAPSHOT (90-day TTL)                                 │
│   └── Full provider JSON for replay/audit                   │
│                                                             │
└─────────────────────────────────────────────────────────────┘
```

### Provider Payload Strategy

Layer 1 must not be built around one CNR, one state, one court, or one provider spelling.

Provider fields are treated as **families of aliases**, not a single schema:

```
Court status:
  Prefer caseStatus / case_status / statusOfCase / stageOfCase.
  Treat generic status as transport/provider status unless no court-specific field exists.
  Disposal fields and decision dates can prove disposed state even when status text is weak.

Timeline:
  Merge rich business-on-date rows with compact hearing-history rows.
  businessOnDate = what happened on that hearing date.
  hearingDate    = next date given from that hearing.
  purpose        = court/cause-list shorthand, useful but not authoritative.
  business text  = richest clerk/proceeding note when available.

Orders:
  Merge interim orders, judgment/final orders, order details, and file records.
  Prefer stable order identity, date, filename, and stored document id over expiring URLs.

Matter context:
  Preserve high-value metadata when present:
  case type statute text, district/state, judge(s), advocates, disposal type,
  contested status, hearing count, order count, IA/process/FIR/subordinate-court fields.
```

The normalized payload is a **loss-minimizing working copy**, not blind trust in provider JSON. Raw snapshots stay available for replay while normalized fields stay stable for UI, CE prompts, readiness packets, and tests.

### The Order PDF Reality

```
┌─────────────────────────────────────────────────────────────┐
│                                                             │
│   WHO PROVIDES THE PDF?                                     │
│   Court registry staff (bench secretary/reader) uploads     │
│   into CIS → eCourts portal → provider API → us            │
│                                                             │
│   IS THERE A PDF FOR EVERY HEARING?                         │
│   No. ~30-40% of hearings produce a downloadable order.     │
│   Most hearings are adjournments with no written order.     │
│                                                             │
│   HOW BIG ARE THEY?                                         │
│   Routine interim: 1-3 pages, 50-200KB                      │
│   Substantive order: 3-10 pages, 100-500KB                  │
│   Final judgment: 10-50 pages, 500KB-3MB                    │
│   Storage per matter: ~1MB (trivial)                        │
│                                                             │
│   WHAT'S IN THEM?                                           │
│   Court name, case number, date, parties present,           │
│   brief procedural note, DIRECTIONS (the gold),            │
│   next date, judge signature.                               │
│                                                             │
│   RELIABILITY?                                              │
│   High Courts: 80%+ orders have PDFs                        │
│   District Courts: 50-70% (varies by court)                 │
│   Upload lag: 24-72 hours after hearing                     │
│   URL expiry: 600 seconds (must download immediately)       │
│                                                             │
└─────────────────────────────────────────────────────────────┘
```

### The Download Pipeline (How It Actually Works)

```
CONFIRM IMPORT (synchronous, <3 seconds)
│
├── 1. Validate snapshot exists and not expired
├── 2. Check for duplicate active CNR
├── 3. Create matter record
├── 4. Auto-create project ("{title} — {CNR}")
├── 5. Store linked_project_id on matter
├── 6. Create timeline rows from hearing history
├── 7. Create obligation candidates from order metadata
├── 8. Create change signals
├── 9. Return 201 to UI immediately
│
└── ASYNC (background, non-blocking)
    │
    ├── For each order with a PDF source:
    │   ├── Atomic claim: set pdf_status = "downloading"
    │   │   (prevents race on double-confirm)
    │   ├── Local/dev: daemon worker thread
    │   ├── Production: FIFO SQS message → dedicated worker Lambda
    │   ├── Download PDF
    │   │   Primary: provider order-md endpoint from CNR + filename
    │   │   Fallback: trusted direct order_url if present
    │   ├── Validate: %PDF magic bytes + size limit
    │   ├── Store in project via DocumentService
    │   ├── Link document to matter (append_document_link)
    │   ├── Link document to timeline row (by order_id/date)
    │   ├── Update action ledger: pdf_status = "downloaded"
    │   ├── Trigger File Processing (parse → chunk → embed)
    │   └── Log success
    │
    ├── If queue/send/download fails (timeout, 403, 404, corrupt):
    │   ├── Mark pdf_status = "unavailable" or "failed"
    │   ├── Log warning (not error — expected for some orders)
    │   └── Next refresh will retry if source becomes available/stale
    │
    └── If no PDF source provided by provider:
        └── Mark pdf_status = "unavailable" immediately
```

### Refresh: The Self-Healing Loop

```
MANUAL "CHECK FOR UPDATES" (lawyer clicks button)
│
├── Call provider with same CNR
├── Diff fresh data against stored matter state
├── For new/changed data:
│   ├── New hearing → append timeline row
│   ├── Richer hearing business text → enrich existing row, no duplicate
│   ├── New order metadata → append to ledger
│   ├── Next date changed → update matter + change signal
│   ├── Court status changed → update matter + change signal
│   └── Previously unavailable PDF now has URL → download it
│
├── Show: "Last checked: just now. 2 changes found."
└── Self-heal: orders that failed last time get retried
    (provider returns fresh URLs on each call)
```

### Edge Cases Handled

```
✅ Double-confirm (idempotent — returns existing matter)
✅ URL expired before download starts (mark unavailable, refresh heals)
✅ Corrupt/non-PDF content from URL (validate magic bytes, reject)
✅ Provider returns metadata but no URL (mark unavailable from start)
✅ Same order downloaded twice (atomic claim prevents race)
✅ Matter already has project (skip creation, reuse existing)
✅ Provider schema changes (raw snapshot preserved, replay later)
✅ File Processing not running (doc stored, processing stays "pending")
✅ Multiple orders on same date (match by order_id, fallback to date+index)
✅ Rich business text appears later or adapter improves (refresh enriches row)
✅ Provider returns sparse data (do not delete old history from one sparse response)
✅ Matter deletion (hard-delete matter data + project; 60-day CNR tombstone only)
```

### What Layer 1 Hands Off to Layer 2

```
LAYER 1 OUTPUT → LAYER 2 INPUT
─────────────────────────────────────────────────────

Downloaded order PDFs (chunked by FP)
  → CE reads chunks to extract court directions

Timeline with temporal context
  → CE knows "this order was from hearing on 15-Feb"

Obligation candidates (metadata-level)
  → CE enriches with actual extracted text + source refs

Matter context (parties, court, case type)
  → CE uses for prompt assembly and domain awareness

Project with all documents
  → MCP document_search scoped to this project only
```

### Layer 1 Does NOT

```
❌ Run any AI / LLM calls
❌ Extract obligations from order text (Layer 2)
❌ Generate readiness packets (Layer 3)
❌ Background poll for updates (manual only)
❌ Know about other matters
❌ Touch Context Engine or MCP Server
❌ Make legal judgments about what orders mean
```

---

## Layer 1 → Layer 2 Transition Readiness

Layer 1 is **complete for beta** and Layer 2's narrow golden path is now built locally. The handoff remains the core product model:

```
LAYER 1 (DONE):
  "Here are the downloaded order PDFs, chunked and embedded.
   Here's which hearing each order belongs to.
   Here are metadata-level obligation candidates.
   The matter has a project with all documents searchable."

LAYER 2 (BUILT GOLDEN PATH):
  "I'll read those chunks with CE/MCP, extract actual court directions,
   create source-linked obligation candidates with confidence labels,
   coverage estimates, short lawyer-action headlines, and let the lawyer
   review them."
```

The critical contract between layers:
- Layer 1 provides the **data** (documents, timeline, metadata)
- Layer 2 provides the **intelligence** (what the orders actually direct)
- Layer 1 never claims to understand order content
- Layer 2 never claims completeness (coverage confidence, not certainty)
- Business Service remains the gate: CE/MCP produce candidates, BS validates, and the lawyer confirms/edits/dismisses before a candidate becomes trusted memory

---

## Layer 2 Deep Dive: Operational Memory (Locked Contracts)

Layer 2 is not "AI extraction" by itself. Layer 2 is the loop that turns available source material into reviewed operational memory.

```
available source
  -> AI candidate
  -> human review
  -> proof/status
  -> readiness memory
```

### What Layer 2 Is

Layer 2 answers:

```
What did the court or lawyer record require someone to do?
Has our side reviewed it?
Is it still open?
Is proof linked?
Can the next-hearing packet safely rely on it?
```

It does not answer:

```
What is the entire legal strategy?
What did every hearing mean?
Did the lawyer truly comply?
What happened in connected CNRs?
```

### The Four Independent Obligation Dimensions

Do not collapse these into one status. The clean mental model is:

```
review_status:    unreviewed | verified | edited | dismissed | cannot_determine
lifecycle_status: open | in_progress | completed | superseded
proof_status:     no_proof | proof_linked | proof_linked_unprocessed
relevance:        our_side | opponent_side | both | unknown
```

Examples:

```
verified + open + no_proof + our_side
  = real direction, still pending, no evidence linked.

verified + completed + proof_linked + our_side
  = lawyer says it is done and linked evidence exists.

unreviewed + open + no_proof + opponent_side
  = AI found possible opponent obligation, but it should not pollute our main task list.

cannot_determine + open + no_proof + unknown
  = keep visible as "needs careful review"; never hide as clean.
```

### Source Coverage Per Hearing

A timeline row can have multiple source flags:

```
has_order
has_note
has_linked_docs
```

These are not mutually exclusive. A hearing can have an order PDF, a lawyer note, and linked documents.

UI should stay simple:

```
Order icon if order exists.
Note icon if no order but note exists.
Blank/neutral if only provider metadata exists.
Detailed source state lives in the drawer/detail view.
```

The readiness packet must always include a short coverage sentence:

```
Based on 3 orders analyzed out of 15 hearings. 2 orders have no PDF.
```

### What Counts As A Source

Strong sources:

- linked court order PDFs;
- lawyer hearing notes;
- lawyer-uploaded filings, receipts, affidavits, evidence, correspondence;
- provider snapshot metadata for dates/status/order availability.

Weak source:

- provider `purpose_of_hearing` strings.

Purpose strings are useful hints for display, but they must not create obligation candidates.

```
Good: "Purpose: Filing Reply. No order available. Add a hearing note if the court gave specific directions."
Bad: "Obligation: File reply" created only from the purpose field.
```

### Hearing Notes

Hearing notes are the lawyer's record.

They are stored as:

```
source_type = user_manual
trust_state = user_verified
```

This means:

- they are trusted as "your note says";
- they are not official court truth;
- they can override stale provider data for readiness display;
- they are context for CE in Layer 2 V1;
- they are not extraction targets until Phase 2.5/post-beta.

Mobile note capture should remain lightweight:

```
date: prefilled
what happened: required free text
next date: optional
```

No categories, no mandatory dropdowns, no guilt for adjournment-only hearings.

### Extraction Trust

Layer 2 V1 extracts only from linked order PDFs.

Confidence is config-driven and mapped to labels:

```
>= 0.75     -> candidate
0.60-0.75   -> needs careful review
< 0.60      -> cannot_determine
```

Never show raw numeric confidence to lawyers.

Every AI candidate must carry:

- source refs;
- confidence label;
- source coverage;
- extraction run ID;
- model/prompt/tool version where safe;
- review status;
- lifecycle status;
- proof status;
- relevance.
- original court wording as `description`;
- short task phrasing as `lawyer_action` when available;
- advisory urgency/repetition/cost/opponent-side signals when supported by the source.

Editing an AI candidate makes the edited text canonical, while preserving the original AI text in review metadata.

Dismissed candidates disappear from the main task list but remain available in a tucked-away dismissed-items/audit view and can be restored.

### Source-Level Versus Candidate-Level Cannot Determine

Use both:

```
source-level cannot_determine
  = the document/page itself was unreadable, regional, scanned, or low-confidence.

candidate-level cannot_determine
  = the text was readable but the legal language was ambiguous.
```

This distinction protects against the false-negative trap. The system must say what it could not read, not only what it found.

### Proof Linking

Proof means lawyer-linked evidence, not automatic compliance.

Proof can be:

- filed pleading;
- e-filing receipt;
- affidavit of service;
- payment receipt;
- court acknowledgment;
- screenshot;
- any other document the lawyer chooses.

Rules:

- one document can prove multiple obligations;
- one obligation can need multiple proof documents;
- File Processing completion is not required to link proof;
- packet copy says `proof linked`, not `complied`, unless the lawyer marks lifecycle status as completed.

### Relevance

Imported matter setup must capture the exact court-listed party or parties the
lawyer represents:

```
representation_context.represented_parties
```

CE extracts responsible party as text. BS maps it against
`representation_context` first, and only falls back to `client_role` for manual
matters:

```
our_side | opponent_side | both | unknown
```

UI grouping:

```
Your side
Opposite side
Both / unclear
```

Opponent obligations are useful context, but they must not flood the main task list.

The card headline should be the lawyer's action, not raw court prose:

```
Good headline: File written statement by 15 June 2026
Court wording: Respondent is hereby directed to file the written statement...
```

If the model emits a pure disposition fact, such as "Appeal dismissed for default without costs", it is not an obligation unless the order also directs a party to act. The validator rejects pure disposition facts and downgrades mixed disposition/direction text.

### Layer 2 V1 Scope

Built locally:

- extraction from linked order PDFs;
- source refs, confidence labels, coverage, relevance;
- review: verify, edit, dismiss, cannot determine;
- proof linking;
- packet coverage line;
- acceptance/edit/dismiss/cannot-determine metrics;
- beta feedback: "Did we miss anything important?";
- capped timeline context and party-role guidance in the extraction query;
- optional advisory judgment fields: lawyer action, obligation kind, urgency/risk, repetition, likely already addressed, and non-obligation flag;
- configured MCP seed/catalog activation from `.env` plus local MCP cache invalidation.

Do not build yet:

- role-gated senior/junior workflows;
- related matter graph;
- auto-supersede;
- proof validation;
- AI learning from review notes;
- cross-matter intelligence;
- extraction from hearing notes.

### Layer 2 To Layer 3 Handoff

Layer 2 hands Layer 3 a reviewed working memory:

```
reviewed obligations
open/superseded/completed lifecycle
proof links
source coverage
unreviewed/cannot-determine warnings
our-side versus opponent-side grouping
```

Layer 3 can then produce a readiness packet without pretending completeness:

```
Based on 3 orders analyzed out of 15 hearings.
2 orders have no PDF.
Latest hearing has no order or note.
Reply filing: proof linked.
Deposit direction: no proof linked.
1 item needs careful review.
```
