# Razorpay Production Go-Live Checklist

Status: pre-live checklist for OmInsights annual Razorpay Orders.
Owner: Business Service / Business Mode.
Last updated: 2026-05-07.

This checklist is the final gate between the current test-mode implementation and live Razorpay money movement. The expected state before this checklist starts is:

- annual self-serve checkout works in Razorpay Test Mode;
- paid activation is backend-confirmed through checkout signature verification and/or webhook reconciliation;
- failed or closed first checkout attempts leave subscription state unchanged;
- downgrade requests are stored as future plan-change requests and do not remove current paid access;
- Enterprise contact is an authenticated in-app inquiry, not a fake mail link;
- runtime wiring uses `RazorpayAdapter`; fakes exist only in tests.

Operational runbook:
- When Razorpay KYC is approved, execute `ominsights-docs/platform/hardening/RAZORPAY_KYC_DONE_EXECUTION_RUNBOOK.md` step by step. That runbook names the exact code switch points, required secrets, live webhook setup, smoke tests, and stop conditions.

## 1. Razorpay Account And KYC

- Razorpay account KYC is approved for live payment acceptance.
- Dashboard is switched to Live Mode before generating live credentials.
- Live API key id and key secret are generated from Razorpay Dashboard.
- Live webhook secret is created separately from the API key secret.
- Razorpay Dashboard alert email is set to an actively monitored operations inbox.
- Required payment methods are enabled for the live account.

## 2. Secrets And Environment

- `RAZORPAY_KEY_ID` is set to the live key id in the production Business Service runtime.
- `RAZORPAY_KEY_SECRET` or `RAZORPAY_KEY_SECRET_NAME` resolves to the live key secret.
- `RAZORPAY_WEBHOOK_SECRET` or `RAZORPAY_WEBHOOK_SECRET_NAME` resolves to the live webhook secret.
- `RAZORPAY_TEST_MODE=false` in production.
- Live key id must be visually checked for the `rzp_live_` prefix during the controlled smoke test.
- No Razorpay key secret or webhook secret appears in frontend code, logs, docs, shell history, or API responses.
- Test credentials are removed from persistent local env files and never copied into production secret stores.

## 3. Webhook Setup

- Webhook URL points to the production Business Service endpoint:
  - `POST /v1/webhooks/razorpay`
- Webhook route is not JWT-authenticated.
- Webhook route validates `X-Razorpay-Signature` against the configured live webhook secret.
- Payload body limit remains enabled at 64 KB.
- Required events are enabled:
  - `payment.captured`
  - `payment.failed`
  - future monthly-only events only when monthly subscriptions ship.
- Webhook duplicate delivery is idempotent by provider event id.
- Out-of-order events reconcile by provider order/payment ids, not event sequence.
- A late `payment.failed` event cannot overwrite an already captured checkout intent.

## 4. Database And Indexes

- Run index setup against the target Atlas cluster:

```bash
cd om-insights-business-service
python3 scripts/setup_mongodb_indexes.py
```

- Verify unique/index coverage for:
  - `checkout_intents.idempotency_key + is_test`
  - `payment_records.provider_payment_id + is_test`
  - `invoice_records.payment_id`
  - `webhook_event_records.provider_event_id + is_test`
  - `plan_change_requests.business_id + request_type + status`
  - `enterprise_inquiries.business_id + created_at`
- Confirm test-mode records are tagged with `is_test=true` and live records will be tagged with `is_test=false`.

## 5. Live-Mode Smoke Test

Use a controlled internal account and the smallest acceptable live annual plan transaction.

- Open `/my/business/subscription` as an authenticated owner.
- Start annual checkout from Free to Starter.
- Confirm checkout opens with the live `key_id`, not `rzp_test_*`.
- Complete one real live payment.
- Verify Checkout signature confirmation succeeds.
- Verify webhook delivery appears in Razorpay Dashboard.
- Verify `GET /v1/businesses/me/subscription` shows active paid access.
- Verify `payment_records`, `invoice_records`, `checkout_intents`, and `webhook_event_records` are consistent.
- Send the same webhook event again from Razorpay Dashboard or a signed replay and verify no duplicate activation.

## 6. Negative Money-Path Tests

Before opening live access to customers, prove these against production-like config:

- Missing webhook signature returns 400 and no state mutation.
- Invalid webhook signature returns 400 and no state mutation.
- Wrong amount in a signed payment capture is rejected and no subscription activates.
- Wrong currency in a signed payment capture is rejected and no subscription activates.
- `payment.failed` for first checkout marks only the checkout/payment attempt failed; subscription remains unchanged.
- Closed checkout in the browser does not create or mutate a subscription.
- Checkout for same plan within the idempotency window returns the same open provider order.
- Checkout after provider order expiry creates a fresh order.
- Cross-business confirmation using another business's provider order id is rejected.

## 7. UX And Support Readiness

- Free, Starter, Professional, Chambers, and Enterprise CTAs show the correct action for each current plan.
- Downgrade and cancel-renewal requests are self-serve requests, not email-only support instructions.
- Pending downgrade/cancel-renewal state is visible after page refresh.
- Enterprise contact opens the in-app inquiry form and persists the request.
- Checkout-closed copy clearly says the plan is unchanged and can be retried.
- Payment-pending copy tells the user the previous plan is preserved while backend verification completes.
- Support can look up by `business_id`, `checkout_intent_id`, `provider_order_id`, and `provider_payment_id`.

## 8. Observability And Alerts

- Structured logs exist for checkout requested, checkout reused, checkout created, checkout confirmed, captured activation, payment failure, webhook rejected, webhook duplicate, webhook processed, webhook failed, downgrade requested, and Enterprise inquiry created.
- Logs do not include Razorpay secrets, webhook signatures, raw webhook bodies, card/UPI details, full Enterprise messages, or phone numbers.
- Webhook event records store `duration_ms`.
- Alert on webhook failures or signature rejects above a small threshold.
- Alert on payment captured in Razorpay but no matching checkout intent.
- Alert on checkout activation confirmation failures.
- Alert on Razorpay webhook disabling email from Dashboard.

## 9. Finance And GST

- Billing profile accepts optional GSTIN and derives GST state code.
- Invalid GSTIN is rejected before invoice metadata is persisted.
- Invoice records include amount, currency, tax fields, plan, billing cycle, and test/live flag.
- Internal finance/export process distinguishes `is_test=true` from live revenue.
- Refund fields exist but self-serve refunds remain out of MVP scope.

## 10. Rollback And Repair

- If live checkout is unhealthy, disable paid CTA from config or deployment flag and preserve current subscriptions.
- Keep existing paid users active while investigating provider failures.
- Admin repair path can reconcile from provider order/payment ids if Razorpay retries are exhausted.
- Never delete customer data because of billing failure or rollback.
- Annual flow remains the only self-serve paid path until monthly subscription retry/update flows have their own release gate.

## Final Go/No-Go

Go live only when all of these are true:

- Razorpay KYC is approved.
- Live credentials and webhook secret are configured only in production secrets.
- Live webhook delivery is verified.
- One controlled live payment activates a paid plan.
- Negative webhook tests do not mutate subscription state.
- Observability is visible in production logs and database ledgers.
- Support has the lookup fields and runbook above.
