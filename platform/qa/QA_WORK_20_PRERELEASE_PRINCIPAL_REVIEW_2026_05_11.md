# QA Work 20: Pre-Release Principal Review

Date: 2026-05-11  
Owner: Codex  
Scope: Business Service, Admin Portal UI, Legal vertical, Business Mode boundary, Legal order PDF ingestion, AWS/PoA alignment, and launch hardening docs.

## Verdict

Controlled beta readiness is strong after this pass, but not a broad production signoff until the production PoA gates are executed against AWS, prod Atlas, SQS, Secrets Manager, and live provider credentials.

No hidden P0 was found in the reviewed code path after the patches below. The remaining risks are P1/P2 operational and boundary-cleanup items, not known correctness blockers for a legal-only controlled beta.

## Steering And PoA Sources Checked

- `.ai-playbooks/bs-playbook.md`
- `.ai-playbooks/bs-agnostic-core-lld.md`
- `.ai-playbooks/bs-vertical-depth-lld.md`
- `.ai-playbooks/ui-playbook.md`
- `.ai-playbooks/ui-agnostic-shell-lld.md`
- `.ai-playbooks/ui-vertical-depth-lld.md`
- `ominsights-docs/platform/hardening/DOCUMENT_PROCESSING_POA_PROD_READINESS_RUNBOOK.md`
- `ominsights-docs/platform/hardening/ENVIRONMENT_AND_SECRETS_MAP.md`

## Findings Fixed

| Severity | Finding | Fix |
|---|---|---|
| P1 | Legal order PDF dedupe was still vulnerable when the provider returned multiple order identities for the same PDF filename or when legacy CNR-prefixed filenames existed beside bare provider filenames. | `LegalOrderPdfDownloadService` now dedupes by source order id, provider filename, normalized filename suffixes, and CNR-prefix-stripped filename keys before dispatch/download. |
| P1 | The order-md download path could call the provider with a CNR-prefixed filename, while the provider endpoint expects the bare order filename. | Provider filename extraction strips a generic 16-character CNR prefix before using the order-md endpoint. |
| P1 | Re-import/archived-matter behavior could create duplicate project files if the new matter had no existing action state but the project already contained the same order PDF. | The local download path re-checks existing project documents inside a process-local lock before uploading. Existing documents are linked instead of re-uploaded. |
| P1 | UI matter detail could hide explicitly linked matter documents when the matter also had a linked project. | The matter document surface now includes documents in the linked project plus explicitly linked matter documents. |
| P2 | Business Service local `make run` only sourced repo-local `.env`, drifting from the workspace-root env standard. | `Makefile` now sources `../.env.local` first, then repo-local `.env` as override. |
| P2 | Production PoA/env docs did not explicitly gate Legal order PDF SQS wiring and smoke proof. | Added `LEGAL_ORDER_PDF_DOWNLOAD_QUEUE_URL` to env docs, PoA Tier 1 gates, deploy steps, legal order PDF proof, and risk table. |
| P2 | Launch hardening docs still referenced the legacy docs folder name and historical test counts as current truth. | Updated references to `ominsights-docs` and changed hardening gates to require recording the current test count. |

## Verification

| Check | Result |
|---|---|
| Targeted Legal order PDF regression tests | 4 passed |
| Business Mode + Legal focused suite | 203 passed |
| Business Service full unit suite | 335 passed, 5 existing JWT-test warnings |
| Business Service route/DI verification | `make verify` passed, app loaded 135 routes |
| Python compile check | Passed for Legal, Business Mode, document processing trigger, and handler files |
| Targeted Ruff check | Passed on touched Legal service, adapter, repository, timeline intelligence, and tests |
| Angular TypeScript check | `npx tsc --noEmit --pretty false` passed |
| Angular production build | Passed with existing SCSS budget warnings |
| Browser sanity | Chrome rendered Legal matter list and detail; timeline latest-first and inline document picker worked with scoped matter document |
| Diff whitespace check | Clean for Business Service, Admin Portal UI, and docs repos |

## Remaining Risks

| Severity | Risk | Why It Matters | Required Follow-Up |
|---|---|---|---|
| P1 before second vertical | Business Mode still directly reads/mutates `vertical_legal_matters` for active-matter repair and over-limit downgrade/restore. | Correct for current Legal beta, but not domain-agnostic enough once another vertical adds plan-gated resources. | Extract a vertical resource-state hook/port before adding the second vertical. |
| P1 before broad production | Production PoA smoke has not been executed in AWS during this review. | Code can be correct while prod queues, env, indexes, secrets, IAM, or provider credentials are wrong. | Execute the PoA Tier 1 gates, including Legal order PDF proof, against the target AWS/prod Atlas environment. |
| P2 before scale | Legal order PDF SQS worker uses the same Lambda artifact and handler as the ASGI app. | Acceptable for MVP, but cold starts may load more app surface than the worker needs. | Split to a worker-specific handler/artifact if cold-start or memory metrics justify it. |
| P2 | Admin Portal SCSS budgets still warn on workspace, subscription, and matter-detail components. | Not a runtime bug, but budgets are losing their ability to catch accidental CSS growth. | Either trim component SCSS or raise budgets deliberately with UI playbook note. |
| P2 | Some QA docs remain historical evidence, not current truth. | Future agents may over-read old QA files if they ignore the docs README hierarchy. | Keep new release evidence concise and ensure future QA reports state whether they are current truth or historical evidence. |

## Scores

| Dimension | Score | Judgment |
|---|---:|---|
| Production readiness | 8.6/10 | Strong controlled-beta posture after fixes; broad prod waits on AWS/PoA proof. |
| Scalability | 8.2/10 | Queue-based order downloads and idempotency are good; worker cold-start shape and Business Mode vertical hook extraction remain. |
| Maintainability | 8.7/10 | Steering alignment is good; docs now point to current truth; one domain-coupling cleanup remains before vertical expansion. |
| AWS readiness | 8.5/10 | CDK has Legal order PDF queue/worker wiring and docs now gate it; real environment proof is still required. |
| PoA alignment | 8.8/10 | Runbook now covers Legal order PDFs; release cannot claim completion until the listed Tier 1 smoke proofs pass. |

## Signoff

Principal review signoff for controlled legal beta code quality: approved with conditions.

Do not call this broad-production ready until the deployment team executes the updated PoA gates in the target AWS account and records proof for:

- prod Atlas indexes and data isolation,
- SQS queue + DLQ + worker trigger,
- `LEGAL_ORDER_PDF_DOWNLOAD_QUEUE_URL` in Lambda env,
- one synthetic CNR import with order PDF linked,
- no duplicate order PDF after archive + re-import,
- readiness packet and Ask AI still work after order ingestion.
