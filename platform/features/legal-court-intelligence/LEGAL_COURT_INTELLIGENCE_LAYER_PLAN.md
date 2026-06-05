# Legal Court Intelligence Layer Plan

Status: implementation reference
Owner: Business Service Legal vertical
Last updated: 2026-05-29

## Current Runtime Truth

The Legal intelligence layer is observe-first. It no longer blocks AI
intelligence brief persistence because a deterministic keyword rule thinks a
claim is unsupported.

Current flow:

```text
trusted court facts + curated evidence packet
  -> CE/MCP legal_case_intelligence_brief
  -> BS parses, repairs recoverable schema shape, and applies temporal/current-status safeguards
  -> BS deterministic rule interpreter records known-pattern findings
  -> BS persists the completed brief unless CE/schema/transport failed
  -> BS queues CE/MCP legal_case_intelligence_faithfulness_judge as observe-only async QA
  -> BS patches the observation and compact summary metadata when judge completes
```

The old enrichment patch path and old blocking-validation path are not current
runtime truth.

## Product Intent

Lawyers should receive the brief they requested. QA should still learn where the
brief may be source-unsupported.

The invariant:

- Deterministic rules are for known, narrow, source-checkable patterns.
- LLM judge findings are for semantic drift discovery.
- Observations are internal QA data, not KB, not prompts, not court facts.
- Mongo rules are runtime policy.
- YAML seed rules are conservative bootstrap defaults only.
- No observation is promoted automatically.

Unspoken truth: a judge can catch semantic drift better than regex, but it is
not a court-data source. A repeated judge finding should usually lead to one of
these deliberate fixes: improve `court_record_facts`, improve source-view
families, improve source-ledger fingerprinting, enrich the intelligence packet,
or add a narrow deterministic rule template.

## Ownership

| Concern | Owner | Rule |
|---|---|---|
| Source coverage classification | BS Legal | Legal vertical owns source-checkable product truth. |
| Deterministic rule interpreter | BS Legal | Mongo selects fixed templates; Mongo cannot execute code. |
| Observation persistence | BS Legal | Learning loop is product QA state. |
| Faithfulness judge tool | MCP/CE execution, BS observation | Tool returns findings only; BS stores observations. |
| Prompt/tool orchestration | CE/MCP | No Legal matter-state writes in CE/MCP. |
| Trusted court facts | BS Legal normalizer/source view | Observations never become trusted facts directly. |

## Package Shape

Business Service:

```text
services/verticals/legal/intelligence/
├── service.py
├── classification.py
├── reference_clarity.py
├── rules/
│   ├── registry.py
│   ├── interpreter.py
│   ├── bootstrap.py
│   └── seed_rules.yaml
├── observations/
│   ├── writer.py
│   ├── candidate_generator.py
│   └── models.py
└── judges/
    ├── ce_request.py
    ├── ce_response.py
    ├── job_service.py
    └── worker.py
```

Summary resilience packages:

```text
services/verticals/legal/matters/summary/schema_recovery/
├── diagnostics.py
├── deterministic.py
├── ce_request.py
├── ce_response.py
└── workflow.py

repositories/verticals/legal/intelligence/
├── legal_intelligence_repository.py
└── legal_intelligence_judge_job_repository.py
```

MCP seed tools:

```text
legal_case_intelligence_brief
legal_case_intelligence_faithfulness_judge
legal_case_intelligence_schema_repair
```

## Schema Resilience

The Legal summary worker uses a bounded recovery ladder:

```text
1 normal summary call
1 full summary retry for retryable malformed schema
1 repair-only call when useful matter-specific content exists in the malformed response
```

The deterministic repair path may only wrap/move existing fields into
`matter_ai_summary`. The MCP repair tool receives only `schema_error_code`,
`raw_failed_response`, `required_contract`, `generation_mode`, and `matter_id`.
It does not receive `court_record_facts`, `source_context`,
`previous_summary`, raw provider payloads, documents, notes, or research
context.

This is a safety boundary. Repair improves product smoothness when the LLM
returned useful content in the wrong envelope. It does not improve legal truth.
If repeated recovery is needed, fix the MCP prompt/schema or packet, not the
retry count.

Recovery metadata is stored under:

```text
model_metadata.schema_recovery
```

Monthly metrics:

```text
summary_schema_retry_count
summary_schema_recovered_count
summary_schema_unrecoverable_count
summary_true_failure_count
```

## Pre-Summary Classification

The pre-classifier runs while building the Legal matter intelligence packet. It
adds source-coverage context under `provider_evidence.legal_intelligence`.

It may reason over curated Legal-owned sources:

```text
court_record_facts
timeline events
orders and order text excerpts
applications/IAs
notices/process/registry/source-view families when present
reference clarity context
source quality warnings
```

It must not treat raw provider ambiguity as fact. Missing order text means
unknown, not absent. Generic court shorthand such as `CALL WITH IAS` means the
IA exists or is listed, not that the IA is for injunction/stay/amendment.

## Deterministic Rule Registry

Collection:

```text
vertical_legal_intelligence_rules
```

Rule documents describe behavior, not Python code:

```text
rule_id
rule_type: claim_pattern | source_support | reference_clarity | research_support | safety_phrase | judge_candidate
status: candidate | observe | warn | enforce | disabled
scope.workflows
scope.sections
match.template
match.claim_markers
match.source_markers
match.negative_markers
source_requirements
severity: info | warning | high
message
metadata
disabled
```

Allowed templates in v1:

```text
claim_requires_source_marker
authority_claim_requires_usable_research
ia_relief_requires_application_or_order_support
disposal_basis_requires_final_order_text
party_ordinal_requires_serial
risk_flag_requires_source_ref
trusted_date_language_requires_court_record_fact
manual_verification_assurance_phrase
```

Unknown templates are ignored and logged. This is intentional. Mongo config
must not become remote code execution.

Seed rules are conservative only:

- generic IA cannot become specific relief without source support;
- disposal cannot become merits/final-relief basis without order/judgment text;
- authority-strength language requires usable research;
- statute/section claims require provider evidence or research support;
- party ordinal-name mapping requires serial-backed party data;
- risk flags require source refs;
- upcoming-hearing language requires trusted `court_record_facts.next_date`;
- manual-verification-assurance language creates a high-severity observation and
  warning but does not fail persistence.

## Faithfulness Judge

Tool:

```text
legal_case_intelligence_faithfulness_judge
```

BS sends:

```text
summary_id
matter_id
generation_mode
research_policy
summary_sections
brief_change_summary
court_record_facts
provider_evidence
source_context
previous_summary
current_research
previous_research
source_ref_guide
source_quality
```

The judge returns:

```text
faithfulness_verdict: supported | minor_concerns | material_concerns | insufficient_source_context
findings[]
judge_metadata
```

The judge must not rewrite the brief, provide legal advice, mark a summary
invalid, mutate facts, mutate source ledgers, or promote rules. It runs
asynchronously after summary completion. If the judge is unavailable, stale,
deduped, skipped, or returns invalid schema, the completed brief remains
completed.

Judge job state lives in:

```text
vertical_legal_intelligence_judge_jobs
```

Before creating a job, BS checks for an existing non-terminal job for the same
`summary_id`. At worker start, BS skips the job if the summary is no longer
completed or if a newer completed summary exists for the matter.

Monthly metrics:

```text
judge_job_created_count
judge_job_deduped_count
judge_job_skipped_stale_count
judge_completed_count
judge_unavailable_count
judge_invalid_count
```

## Observation Persistence

Collection:

```text
vertical_legal_intelligence_observations
```

Observation rows include:

```text
observation_id
business_id
matter_id
summary_id
workflow
source_packet_hash
generation_mode
research_policy
classification
deterministic_findings
judge_findings
judge_verdict
rule_hits
source_coverage
candidate_rules
review_status: unreviewed | reviewed | promoted | dismissed
created_at
reviewed_at
reviewed_by
```

Indexes:

```text
(business_id, matter_id, created_at)
(summary_id, workflow)
(review_status, created_at)
(judge_verdict, created_at)
(rule_hits.rule_id, created_at)
```

Summary metadata stores compact trace only:

```text
model_metadata.legal_intelligence.classification_id
model_metadata.legal_intelligence.rule_finding_count
model_metadata.legal_intelligence.judge_verdict
model_metadata.legal_intelligence.judge_finding_count
model_metadata.legal_intelligence.high_severity_count
model_metadata.legal_intelligence.observation_id
model_metadata.legal_intelligence.source_coverage_level
```

## UX Policy

No v1 lawyer-facing judge modal. No blocking state. No raw finding list.

The lawyer sees:

- the completed brief;
- existing warnings only for high-severity safety/product issues;
- the normal source-ledger refresh status from Problem 4.

Internal QA sees:

- observations;
- rule hits;
- judge verdicts;
- candidate rules.

## Learning Loop

Every 30 days or after 1000 new real CNR imports:

1. Aggregate observations by finding type, rule id, court type, case type, and
   judge verdict.
2. Identify noisy false positives. Disable or demote Mongo rules.
3. Identify repeated unsupported-claim patterns. Add deterministic templates
   only when the pattern is source-checkable and low false-positive.
4. If the issue is missing evidence, improve the curated packet or normalizer.
5. If provider shape changed, update source-view/normalizer evidence docs first.
6. Never promote LLM judge output directly into court facts.

Corpus growth can improve shorthand patterns, IA/application support rules,
source packet enrichment, and deterministic templates.

Corpus growth cannot solve true legal merits, nuanced binding-authority strength,
lawyer-specific risk tolerance, or whether an external legal research provider
returned complete law.

## Verification Gates

Required backend checks:

```text
pytest tests/verticals/legal/test_legal_intelligence.py tests/verticals/legal/test_import_service.py tests/verticals/legal/test_matter_ai_summary_workflow.py -q
python3 -m py_compile app.py
ruff check .
```

Required MCP checks:

```text
pytest tests/unit/scripts tests/unit/tool_catalog -q
pytest tests/unit/models/test_legal_obligation_tool_contract.py -q
```
