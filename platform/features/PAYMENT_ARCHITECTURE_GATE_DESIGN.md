# Payment Architecture Gate Design

Status: Implemented for test-mode annual Razorpay Orders; live-mode enablement is gated by KYC, live keys, webhook setup, and the production checklist.
Version: 0.2
Last updated: 2026-05-07
Kiro design: `.kiro/specs/payment-architecture-gate/design.md`

This document is the durable `ominsights-docs` pointer for the Payment Architecture Gate design. The full design lives in the Kiro spec so implementation can proceed through the requirements-first flow.

## Design Verdict

Payments belong to Business Service core through the existing Business Mode bounded context. They do not belong to Legal vertical depth, Context Engine, MCP Server, File Processing, or frontend-only state.

Current implementation note:
- Runtime wiring uses the real Razorpay adapter. Test doubles are allowed only in unit/integration tests.
- Annual self-serve checkout is implemented first. Monthly subscriptions, refunds, and automated renewal jobs remain future work behind explicit release gates.
- The only remaining live-money blocker is production Razorpay readiness after account KYC: live keys, live webhook secret, dashboard event configuration, and one live-mode smoke transaction.
- The exact "KYC done" execution path is captured in `ominsights-docs/platform/hardening/RAZORPAY_KYC_DONE_EXECUTION_RUNBOOK.md`; use it before enabling live checkout for real users.

The design chooses:

- existing Business Mode bundle as the Billing Module Root;
- annual Razorpay Orders or Payment Links first;
- monthly Razorpay Subscriptions after annual flow proves webhook/state correctness;
- webhook/provider truth as the only paid activation path;
- OmInsights UI polling backend subscription state after checkout;
- Business Mode resource counts as the paid-limit hot path;
- verticals publishing generic resource deltas, not owning billing;
- test/live mode tagging from the first record;
- SQS/Redis/self-serve refunds only behind explicit triggers.
- webhook router mounted outside JWT auth and protected by Razorpay signature verification;
- webhook idempotency keyed from Razorpay `X-Razorpay-Event-Id`, not a generated payload fallback;
- Razorpay secrets in server settings, non-secret billing constants in billing config;
- one current SubscriptionRecord per business, with payment history in payment records.

## Boundary Summary

| Layer | Payment responsibility |
|-------|------------------------|
| Business Service core | payment models, repos, services, Razorpay adapter, checkout, webhook, subscription transitions, invoices, billing profile |
| Business Mode feature module | MVP module root and bounded context |
| OmInsights UI Shell | Plan & Usage, checkout initiation, payment result, billing profile, invoice history |
| UI shared components | generic usage/prompt chrome only |
| Legal vertical | resource-count deltas and contextual upgrade copy only |
| CE/MCP/File Processing | no payment responsibility |

## Implementation Sequence

1. Best-valid-access resolver and tests.
2. Billing models/repositories.
3. Business Mode resource counters for paid limits.
4. Provider adapter protocol and test-only fake adapter.
5. Annual checkout intent and idempotency.
6. Webhook ledger and annual payment activation.
7. Billing profile, GST, invoice metadata.
8. OmInsights UI checkout and polling.
9. Payment/invoice history.
10. Razorpay test-mode E2E.
11. Monthly subscriptions.

See `.kiro/specs/payment-architecture-gate/design.md` for data models, endpoints, flows, indexes, observability, failure handling, and QA.

## Live Money Switch Points

The implementation intentionally keeps the live switch small:

- server settings switch credentials and `RAZORPAY_TEST_MODE=false`;
- Business Mode bundle continues to instantiate `RazorpayAdapter`;
- Razorpay Dashboard sends live events to `/v1/webhooks/razorpay`;
- UI keeps using server-provided checkout options and backend confirmation;
- no frontend code or test fake is part of live activation.
