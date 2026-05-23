# Legal Court Intelligence Layer Plan

Status: implementation reference
Owner: Business Service Legal vertical
Last updated: 2026-05-23

## How To Use This Document

Use this as the feature contract for the Legal court intelligence layer. The
binding implementation laws are the compact rows promoted into `.ai-playbooks/`.
This document explains the design, the safety model, and the QA gates.

## Intent

The Legal matter summary pipeline already works:

```text
CNR import -> matter_brief -> CE/MCP summary chain -> BS stores summary
Summary enrichment -> matter_source_packet -> CE/MCP patch tool -> BS patch applier -> BS stores version
```

The intelligence layer wraps this pipeline without changing CE or MCP:

```text
PRE  classify CNR-native source coverage and legal specificity risk
POST validate generated summary sections or enrichment patches
LEARN write observations and candidate rules for review
```

Unspoken truth: a deterministic rule is only safer than an LLM when it knows
which sources were examined. If a source was not examined, the correct state is
`unknown`, not `absent`.

## Service Ownership

| Concern | Owner | Rule |
|---|---|---|
| CNR payload classification | BS Legal | Legal-specific product truth belongs in the vertical. |
| Specificity validation | BS Legal | BS decides what can be persisted as matter state. |
| Rule registry and overrides | BS Legal | Rules are data-defined and operationally disableable. |
| Observations and candidates | BS Legal | Learning loop is review-owned, not self-promoting. |
| Prompt/tool orchestration | CE/MCP | No Legal CNR hard guards in CE or MCP Python code. |

## Runtime Attachment Points

### PRE Classification

Runs before `_build_matter_ai_summary_brief(...)` completes.

Input:

```text
normalized eCourts payload
persisted matter fields
provider quality warnings
```

Output is injected into:

```text
matter_brief.provider_evidence.legal_intelligence
```

Core output fields:

```text
data_quality: thin | standard | rich
matter_category: civil_os | ni_138 | criminal | execution | family | unknown
stage_specificity: vague | clear
order_text_available: true | false
authority_search_useful: true | false
allowed_legal_markers: []
forbidden_inferences: []
summary_mode: standard | cautious | minimal
source_coverage: LegalSourceCoverageSnapshot
```

### Examined Source Definition

PRE classification may reason only over CNR-native fields:

```text
matter.acts_sections
matter.case_type and matter.case_type_full
matter.court_stage and matter.current_purpose
matter.last_business_text
timeline titles, descriptions, business_text, next_purpose
order title, filename, text_excerpt, order text, markdown when available
IA/application business text, particulars, status, remarks
legal_provisions and procedural_signals
provider source_quality warnings
```

PRE classification does not examine:

```text
uploaded documents not searched yet
Indian Kanoon authorities not fetched yet
lawyer notes added after import
future obligation or readiness packets
```

### POST Validation

Runs after CE response parsing and before persistence.

| Workflow | POST input | Behavior |
|---|---|---|
| Initial generation | full `summary_sections` | Reject unsupported Legal-specific claims before `mark_completed`. |
| Court refresh | full regenerated `summary_sections` | Same as initial generation. |
| Enrichment | each `patch_operation.value` | Reject only offending patch operations before the patch applier. |

For enrichment, a bad patch does not poison the entire run. If one patch claims
`Order XXXIX` without source support, that patch is rejected and valid patches
still apply. If all patches are rejected only by the specificity guard, BS
creates a safe no-change enrichment version with warnings.

## Rule Model

Rule types:

```text
hard_guard      source-truth constraints, enforceable after QA proof
classifier      labels matter/data quality, never blocks by itself
advisory_hint   improves warnings or prompts, never blocks
```

Rule statuses:

```text
candidate -> observe -> warn -> enforce -> disabled
```

Day 1 enforcement is intentionally narrow:

```text
Vague IA guard:
  "CALL WITH IAS" or generic IA listing cannot become temporary injunction or
  Order XXXIX unless examined source or cited evidence says so.

Stage-only guard:
  stage/purpose text alone cannot create a specific relief type.

Statute guard:
  if examined CNR-native source fields do not mention a statute, the summary
  cannot assert that statute as source fact.

Authority absence guard:
  if research_results contains zero usable authorities, precedent_summary must
  honestly say no provider-backed authorities were found.

Source-ref guard:
  risk flags and enrichment patches must carry resolvable source refs.

Coverage-aware guard:
  missing order text means unknown. It is not proof of legal absence.
```

## Kill Switch And Overrides

Environment settings:

```text
LEGAL_INTELLIGENCE_KILL_ALL=false
LEGAL_INTELLIGENCE_PRE_CLASSIFICATION_ENABLED=true
LEGAL_INTELLIGENCE_POST_VALIDATION_ENABLED=true
LEGAL_INTELLIGENCE_POST_VALIDATION_MODE=enforce
LEGAL_INTELLIGENCE_RULE_CACHE_TTL_SECONDS=300
```

Operational behavior:

```text
LEGAL_INTELLIGENCE_KILL_ALL=true disables PRE and POST immediately.
Mongo overrides in vertical_legal_intelligence_rules win over YAML seed rules.
Per-rule disabled=true skips the rule on the next registry load.
Rule cache defaults to 300 seconds.
New production-learned rules start in observe unless explicitly promoted.
```

Incident flow:

```text
1. Disable the bad rule in Mongo or set the global kill switch.
2. Retry affected failed summary or enrichment runs.
3. Add negative fixtures from the incident.
4. Fix the rule or demote it to observe.
```

## Persistence

Collections:

```text
vertical_legal_intelligence_rules
vertical_legal_intelligence_observations
```

Observation shape:

```text
observation_id
business_id
matter_id
summary_id
workflow: initial | enrichment | court_refresh
classification
validation_result
rule_hits
source_coverage
candidate_rules
created_at
```

Summary metadata stores only compact trace data:

```text
model_metadata.legal_intelligence.classification_id
model_metadata.legal_intelligence.validation_mode
model_metadata.legal_intelligence.validation_status
model_metadata.legal_intelligence.rule_hit_count
model_metadata.legal_intelligence.rejected_patch_count
model_metadata.legal_intelligence.source_coverage_level
```

Do not put intelligence observations into KB. Do not feed observations back into
prompts automatically.

## Learning Loop

```text
Production or corpus run
  -> PRE classification records source coverage
  -> POST validation records rule hits and misses
  -> candidate rule generator emits review candidates
  -> human review promotes candidate to observe, warn, or enforce
```

No self-promotion. A rule becomes enforceable only after reviewed fixtures show
zero known false positives for the intended scope.

## QA Checkpoints

| Checkpoint | Gate |
|---|---|
| CP1 | PRE classifier marks examined and unexamined fields correctly. |
| CP2 | Missing order text produces unknown coverage, not absent coverage. |
| CP3 | Unsupported `Order XXXIX` claims fail POST validation. |
| CP4 | Explicit source text mentioning `Order XXXIX` allows the marker. |
| CP5 | Enrichment POST validation rejects offending patches only. |
| CP6 | Evidence chunks can override PRE-forbidden markers when cited text supports them. |
| CP7 | Authority absence guard blocks false precedent support. |
| CP8 | Kill switch bypasses classification and validation. |
| CP9 | Mongo partial override can disable a YAML seed rule. |
| CP10 | Initial summary and enrichment regression tests stay green. |

## Non-Scope

```text
No Legal-specific CE route or recipe.
No MCP native handler for CNR rules.
No obligation creation from summary prose.
No readiness decisions from generated summary prose.
No automatic promotion of learned rules.
No broad Indian-law rule engine that pretends to know unexamined facts.
```
