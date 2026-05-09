# Razorpay KYC Done Execution Runbook

Status: ready-to-execute runbook for the moment Razorpay live activation/KYC is approved.
Owner: Business Service / Business Mode.
Last updated: 2026-05-07.

Use this runbook when the founder says: "Razorpay KYC is done." The goal is to move from test-mode-ready to live-money-ready without rediscovering the payment architecture.

## Current Known-Good Starting Point

- Runtime payment wiring uses `RazorpayAdapter`; fake adapters exist only in tests.
- Annual self-serve checkout uses Razorpay Orders.
- The UI opens real Razorpay Checkout and never grants access directly.
- Paid activation is backend-confirmed through provider webhook and/or server-side checkout signature confirmation.
- Subscription activation is idempotent and validates provider order id, amount, currency, and captured status.
- Webhook route is `POST /v1/webhooks/razorpay`; it is signature-authenticated, not JWT-authenticated.
- Downgrade/cancel-renewal requests preserve paid access until renewal/period end.

## Stop Conditions

Stop and do not enable live checkout if any of these are true:

- Razorpay account is still in Test Mode or KYC is pending.
- Live API key id, key secret, or live webhook secret are missing.
- Production webhook URL is not configured in Razorpay Dashboard.
- Production Business Service cannot reach Razorpay Orders and Payments APIs.
- Production Atlas indexes have not been run.
- UI production build or critical Business Service tests fail.
- Any negative webhook test mutates subscription state.

## Execution Order

### 1. Confirm Razorpay Live Dashboard State

- Switch Razorpay Dashboard to Live Mode.
- Confirm KYC/live activation is approved.
- Confirm account support email and alert email go to a monitored OmInsights inbox.
- Confirm payment methods needed for annual plans are enabled.

### 2. Create Live Secrets

Create or rotate these production secrets:

- `RAZORPAY_KEY_ID`: live key id, expected prefix `rzp_live_`.
- `RAZORPAY_KEY_SECRET`: live key secret, stored only in Secrets Manager or the approved production secret path.
- `RAZORPAY_WEBHOOK_SECRET`: live webhook secret, separate from the key secret.
- `RAZORPAY_TEST_MODE=false`.

Never commit live keys to repo files, `.env` files, docs, shell history, or frontend environment files.

### 3. Verify Code Switch Points

These files contain the live-money switch comments:

- `om-insights-business-service/config/settings.py`
  - live/test mode is configuration-only;
  - no code branch should swap to a fake adapter.
- `om-insights-business-service/api/v1/business_mode/dependencies.py`
  - runtime adapter is `RazorpayAdapter`.
- `om-insights-business-service/api/v1/business_mode/razorpay_adapter.py`
  - only public checkout key is returned to browser;
  - provider notes remain minimal and non-sensitive.
- `om-insights-business-service/api/v1/business_mode/webhook_routes.py`
  - webhook route has no JWT dependency;
  - Razorpay signature verification is the auth boundary.
- `om-insights-business-service/api/v1/business_mode/payment_service.py`
  - subscription activation happens only after provider-truth validation.
- `om-insights-admin-portal-ui/admin-portal/src/app/core/services/razorpay-checkout.service.ts`
  - no fake success shortcut is allowed in the UI.

### 4. Configure Razorpay Live Webhook

Webhook URL:

```text
https://<production-api-domain>/v1/webhooks/razorpay
```

Required events for annual MVP:

- `payment.captured`
- `payment.failed`

Use the live webhook secret from Step 2. Do not reuse the test webhook secret.

### 5. Deploy Production Config

Deploy Business Service with live Razorpay settings and deploy the Admin Portal normally. No frontend Razorpay secret is required.

Required post-deploy checks:

```bash
cd om-insights-business-service
python3 -m py_compile \
  api/v1/business_mode/payment_service.py \
  api/v1/business_mode/razorpay_adapter.py \
  api/v1/business_mode/webhook_routes.py \
  api/v1/business_mode/payment_routes.py
python3 -m pytest tests/business_mode tests/verticals/legal -q
python3 scripts/setup_mongodb_indexes.py

cd ../om-insights-admin-portal-ui/admin-portal
npm run build -- --configuration=production
```

### 6. Live Smoke Test With Controlled Account

Use a founder-owned/internal test business.

1. Open `/my/business/subscription`.
2. Start Free -> Starter annual checkout.
3. Confirm checkout key is `rzp_live_*`, not `rzp_test_*`.
4. Complete the smallest acceptable live payment.
5. Confirm `/v1/businesses/me/subscription` shows active Starter.
6. Confirm records exist and are consistent:
   - `checkout_intents`
   - `payment_records`
   - `invoice_records`
   - `webhook_event_records`
   - `subscriptions`
7. Confirm all live records have `is_test=false`.

### 7. Negative Money-Path Tests

Run these immediately after the live smoke test:

- Replay the same live webhook event and verify duplicate no-op behavior.
- Send missing-signature webhook and verify 400/no state mutation.
- Send invalid-signature webhook and verify 400/no state mutation.
- Attempt cross-business checkout confirmation and verify rejection.
- Close checkout before payment and verify subscription remains unchanged.
- Confirm wrong amount/currency cannot activate a subscription in a signed/provider-confirmed path.

### 8. Observability Gate

Confirm production logs/records show these without secrets or raw payment payloads:

- checkout requested
- checkout reused
- checkout created
- checkout confirmed
- captured payment activated subscription
- payment failure recorded
- webhook rejected
- webhook duplicate ignored
- webhook processed
- webhook failed
- downgrade requested
- Enterprise inquiry created

Confirm alerts or manual monitoring exist for:

- webhook failures/signature rejects;
- Razorpay captured payment without matching checkout intent;
- checkout confirmation failures;
- Razorpay provider API failures;
- webhook delivery disabled/unhealthy warning in Dashboard.

### 9. Support And Repair Readiness

Before enabling public paid CTA, support must be able to look up a payment by:

- `business_id`
- `checkout_intent_id`
- `provider_order_id`
- `provider_payment_id`
- `provider_event_id`

If Razorpay webhook retries are exhausted, repair must reconcile from provider order/payment ids and must not delete or downgrade customer data automatically.

## Final Live Enablement Decision

Enable live checkout for real users only when:

- live smoke test passes;
- negative money-path tests pass;
- observability is visible;
- support lookup fields are proven;
- GST/invoice operational path is agreed for first paid customers;
- rollback plan is understood: disable paid CTA/config while preserving current paid subscriptions.

## Do Not Change During Live Switch

- Do not replace the real runtime adapter with a fake.
- Do not activate plans from frontend redirect alone.
- Do not store card, UPI, OTP, bank, or full raw webhook payload data.
- Do not introduce monthly subscriptions in the same release.
- Do not add self-serve refunds in the same release.
- Do not migrate or delete user matter data because of billing state.

