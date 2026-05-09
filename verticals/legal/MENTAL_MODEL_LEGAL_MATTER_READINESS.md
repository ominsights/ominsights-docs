# Mental Model: Building Legal Matter Readiness for Indian Solo/Small Firm Lawyers

A techie's guide to understanding the product from the lawyer's shoes.

Last updated: 2026-05-09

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
│   Collection: vertical_legal_court_imports                   │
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
│   SQS worker in production).                                │
│   Failed downloads self-heal on next refresh.               │
│                                                             │
│   Status: LOCKED ✓ (local), SQS deferred for prod deploy   │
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
├── 2. Check for duplicate CNR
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
    ├── For each order with a PDF URL:
    │   ├── Atomic claim: set pdf_status = "downloading"
    │   │   (prevents race on double-confirm)
    │   ├── Download PDF (httpx, follow redirects, timeout)
    │   ├── Validate: %PDF magic bytes + size limit
    │   ├── Store in project via DocumentService
    │   ├── Link document to matter (append_document_link)
    │   ├── Link document to timeline row (by order_id/date)
    │   ├── Update action ledger: pdf_status = "downloaded"
    │   ├── Trigger File Processing (parse → chunk → embed)
    │   └── Log success
    │
    ├── If download fails (timeout, 403, 404, corrupt):
    │   ├── Mark pdf_status = "unavailable" or "failed"
    │   ├── Log warning (not error — expected for some orders)
    │   └── Next refresh will retry if URL becomes available
    │
    └── If no URL provided by provider:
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
│   ├── New order metadata → append to ledger
│   ├── Next date changed → update matter + change signal
│   ├── Status changed → update matter + change signal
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
✅ Matter deletion (soft-delete, project follows existing cleanup pattern)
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

Layer 1 is **complete for beta**. The handoff to Layer 2 is clean:

```
LAYER 1 (DONE):
  "Here are the downloaded order PDFs, chunked and embedded.
   Here's which hearing each order belongs to.
   Here are metadata-level obligation candidates.
   The matter has a project with all documents searchable."

LAYER 2 (NEXT):
  "I'll read those chunks with CE, extract actual court directions,
   create source-linked obligation candidates with confidence scores
   and coverage estimates, and let the lawyer review them."
```

The critical contract between layers:
- Layer 1 provides the **data** (documents, timeline, metadata)
- Layer 2 provides the **intelligence** (what the orders actually direct)
- Layer 1 never claims to understand order content
- Layer 2 never claims completeness (coverage confidence, not certainty)
