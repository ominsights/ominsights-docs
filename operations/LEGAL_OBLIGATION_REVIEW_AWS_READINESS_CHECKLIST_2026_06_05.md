# Legal Obligation Review AWS Readiness Checklist

Status: release checklist for the matter-level Legal obligation review workflow.
Scope: Business Service, UI, MCP tool catalog, Context Engine/MCP runtime, and
the later AWS deployment/smoke path.

This document is not proof that production is deployed. It records the checks
to run before and after moving the feature to AWS.

## Current Runtime Model

The product workflow is documented in
`../verticals/legal/LEGAL_MATTER_OBLIGATION_REVIEW_WORKFLOW_2026_06_05.md`.

AWS should run the same product flow with production transports:

1. UI calls Business Service `POST /matters/{matter_id}/obligations/review`.
2. Business Service creates or replays a `legal_matter_obligation_review` run.
3. Business Service sends one FIFO SQS message for the matter.
4. `LegalObligationReviewWorkerFunction` consumes the message.
5. Worker rebuilds the source packet and validates the packet hash.
6. Worker calls Context Engine structured extraction with
   `legal_matter_obligation_extraction`.
7. Context Engine calls MCP through the internal CE/MCP runtime.
8. Business Service validates returned source refs and merges candidates.
9. UI polling reads `GET /obligations/review-status` and reloads obligations.

Local development may use `LEGAL_OBLIGATION_REVIEW_LOCAL_WORKER_ENABLED=true`
when no queue URL is set. AWS must use SQS and must not depend on the local
worker fallback.

## Static Path Checks Completed

The Business Service CDK source contains the required obligation-review AWS
paths:

- FIFO SQS queue: `ominsights-prod-legal-obligation-review.fifo`
- FIFO DLQ: `ominsights-prod-legal-obligation-review-dlq.fifo`
- Business Service Lambda env:
  - `LEGAL_OBLIGATION_REVIEW_QUEUE_URL`
  - `LEGAL_OBLIGATION_REVIEW_CE_TIMEOUT_SECONDS=90`
- Worker Lambda: `LegalObligationReviewWorkerFunction`
- Worker handler:
  `lambda_handlers.legal_obligation_review_worker.handler`
- SQS event source:
  - `batch_size=1`
  - `report_batch_item_failures=True`
- IAM grants:
  - BS Lambda can send messages to the obligation review queue.
  - Obligation review worker Lambda can consume messages.

The MCP catalog was seeded in the currently configured Mongo target and checked
for these tool rows:

- Present: `legal_matter_obligation_extraction`
- Present: `legal_case_intelligence_brief`
- Present: `legal_case_intelligence_schema_repair`
- Absent: `legal_order_obligation_extraction`

## Pre-Deploy Checks

Run these before deploying Business Service to AWS:

```bash
cd /Users/yaswanthmuppala/Om_Projects/om-insights-business-service
git switch main
git pull --ff-only origin main
make -n cdk-synth
```

Expected dry-run shape:

- `make cdk-synth` builds the Lambda artifact first.
- `make cdk-diff` builds the Lambda artifact first.
- No AWS deploy command is run by the dry-run.

When ready to synthesize locally, Docker Desktop must be running because the
Lambda artifact is packaged in the AWS SAM Python 3.11 ARM image:

```bash
docker info
make cdk-synth
```

Do not treat a successful synth as production proof. It only proves local
packaging and CloudFormation generation.

## Deploy Order

Use this order when moving the feature to AWS:

1. Deploy or confirm CE/MCP ECS sidecar runtime is healthy behind the internal
   ALB.
2. Reseed MCP tools from the MCP repo against the production MCP database:

   ```bash
   cd /Users/yaswanthmuppala/Om_Projects/om-insights-mcp-servers
   make seed-tools
   ```

3. Invalidate MCP tool catalog cache after seeding:

   ```bash
   curl -X POST "$MCP_SERVER_URL/internal/cache/invalidate-tools?business_id=prod-smoke"
   ```

   Include the internal service key header through the secure deployment
   method. Do not paste secret values into docs, logs, or chat.

4. Deploy Business Service from latest `main`.
5. Deploy UI from latest `main`.
6. Confirm the UI build includes the retry rerun fix:
   `Fix obligation review retry rerun (#87)`.

## Post-Deploy Smoke

Run one real controlled smoke matter:

1. Open a Legal matter with court facts or linked material.
2. Open the Obligations tab.
3. Click `Review sources`.
4. Confirm the response status becomes `queued` or `started`, not immediate
   `failed`.
5. Confirm CloudWatch shows the worker receiving the SQS message.
6. Confirm the worker calls CE and CE calls MCP with
   `legal_matter_obligation_extraction`.
7. Confirm the run reaches `completed`, `partial`, or a product-safe failure.
8. Confirm `vertical_legal_ai_extraction_runs` has:
   - `workflow_kind=legal_matter_obligation_review`
   - current `source_packet_hash`
   - `queued_at`
   - `started_at`
   - terminal timestamp
9. Confirm obligation candidates are written only when source refs validate.
10. Confirm the UI reloads obligations and shows candidate rows for lawyer
    review.

If the run fails, classify the layer before fixing:

- immediate failed with no `queued_at`: BS queue/env/transport issue
- queued but no worker log: SQS event source or Lambda permission issue
- worker started but CE unavailable: internal ALB/CE auth/connectivity issue
- CE ran but tool unavailable: MCP seed/cache/catalog issue
- CE/tool returned data but no candidates saved: source-ref validation or parser
  issue

## Observability Checks

CloudWatch logs to inspect during smoke:

- Business Service Lambda route logs for the review request.
- Obligation review worker Lambda logs.
- Context Engine structured extraction logs.
- MCP tool execution logs.

Mongo collections to inspect:

- `business-service.vertical_legal_ai_extraction_runs`
- `business-service.vertical_legal_matter_timeline`
- `business-service.vertical_legal_matter_source_ledger`
- `business-service.vertical_legal_action_ledger`
- `mcp-server.tools`
- `mcp-server.tool_executions`

SQS checks:

- queue visible messages should return to zero after worker completion
- DLQ should remain empty after the smoke
- duplicate click should not create duplicate completed runs for the same
  non-forced packet
- failed UI retry should send `force_rerun=true` and create a fresh run

## Rollback And Recovery

If AWS smoke fails after deploy:

- Do not delete obligation candidates manually unless they are confirmed bad
  and scoped to the smoke matter.
- Use the run status and timestamps to identify the failed layer.
- If MCP catalog is stale, reseed and invalidate cache before changing code.
- If SQS worker is failing repeatedly, inspect the DLQ and worker logs before
  redriving.
- If matter sources changed during a run, the correct outcome is a failed run
  asking for a fresh review.

The old `legal_order_obligation_extraction` path should not be restored. If the
matter-level path fails, fix the queue/catalog/runtime issue rather than
returning to order-PDF-only extraction.
