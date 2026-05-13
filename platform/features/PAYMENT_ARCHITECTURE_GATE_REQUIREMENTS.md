# Payment Architecture Gate Requirements

Status: Draft requirements for review. No design, task breakdown, or implementation is approved by this document.
Version: 0.1
Last updated: 2026-05-05
Audience: OmInsights product, Business Service, Admin Portal UI, release reviewers, and future Kiro/Codex agents
Kiro spec: `.kiro/specs/payment-architecture-gate/requirements.md`

This document is the durable `ominsights-docs` copy of the Payment Architecture Gate requirements. The Kiro spec mirrors these requirements so implementation agents can work in a requirements-first flow.

## Executive Gate

OmInsights should do one focused Payment Architecture Gate before Razorpay implementation. This gate exists because payments are not just another integration. Once webhooks write subscription state, architecture mistakes become money-path regressions, support tickets, invoice errors, and user-trust damage.

The correct MVP posture is:

- keep the existing Business Mode bundle as the Billing Module Root;
- build payment objects and services inside that bounded context;
- activate paid plans only from verified webhook/provider truth;
- make annual payment the first money-safe path;
- keep the UI thin and polling backend truth;
- store GST/invoice/refund ingredients from day one;
- avoid heavyweight infra until a clear trigger appears.

## Locked Decisions

| Area | Decision |
|------|----------|
| DI boundary | Keep Business Mode bundle as Billing Module Root for MVP |
| Container promotion | Defer until a non-billing core service needs direct access |
| Payment provider | Razorpay first for India |
| Annual billing | Use Razorpay Orders or Payment Links first |
| Monthly billing | Use Razorpay Subscriptions after annual path proves the state machine |
| Paid activation | Webhook/provider truth only, never frontend redirect |
| Effective access | Best valid access wins across grants, subscription, and Free |
| Failed first checkout | No subscription state change |
| Resource counts | Mutation-updated counts before paid enforcement |
| GST | Capture invoice ingredients from day one |
| Refunds | Model fields now, admin/manual flow first |
| Webhook scale | Synchronous MVP allowed, SQS only after timeout/retry trigger |
| Test/live boundary | First-class `is_test` records and mode-aware adapter |
| Expired order retry | Recreate expired provider orders instead of returning them |
| Founding transition | Founding grants and paid subscriptions coexist under best-valid-access rules |

## MVP Scope

Build:

- Payment_Service, PaymentRepository, BillingProfileRepository, InvoiceRepository, WebhookEventRepository, and CheckoutIntentRepository.
- Razorpay_Adapter with Orders-first annual checkout and clean monthly subscription extension points.
- Checkout idempotency.
- Webhook signature verification and event idempotency.
- Payment_Record, Billing_Profile, Invoice_Record, Webhook_Event_Record, and Checkout_Intent models.
- Best-valid-access resolver patch.
- Resource-count correctness for paid limit checks.
- UI checkout start, delayed activation polling, failed/closed checkout state, annual-first plan display, and payment history.
- Test/live mode separation.

Do not build yet:

- self-serve refunds;
- full SQS webhook processing unless latency/retry triggers fire;
- Redis/Valkey rate-limit migration;
- full team seat management;
- Stripe or multi-provider buyer choice;
- accounting-system sync.

## Requirements Index

The authoritative acceptance criteria live in the Kiro spec:

`.kiro/specs/payment-architecture-gate/requirements.md`

Requirement summary:

1. Billing Module Boundary.
2. Payment And Billing Model Placement.
3. Best Valid Access Wins.
4. Paid-Limit Resource Count Correctness.
5. Checkout Idempotency.
6. First Charge Failure Leaves No State Change.
7. Webhook Truth For Paid Activation.
8. Webhook Idempotency And Out-Of-Order Handling.
9. Razorpay Test And Live Boundary.
10. Annual Orders First.
11. Monthly Subscriptions After Annual Flow.
12. Subscription State Machine.
13. Upgrade Mid-Cycle.
14. Downgrade Mid-Cycle.
15. Recurring Payment Failure And Payment Method Update.
16. Annual Renewal Window.
17. Billing Profile And GST.
18. Invoice And Payment History.
19. Refund Metadata Now, Admin Flow Later.
20. UI Payment Flow Contract.
21. Observability And Support Repair.
22. Webhook Processing Scalability Trigger.
23. Security And Secrets.
24. Release And QA Gate.

## Build Order Recommendation

1. Patch effective access to best valid access wins and test it.
2. Add billing models/repositories and indexes with fake-provider tests.
3. Move active matter/custom tool paid counters to mutation-updated resource counts.
4. Add Razorpay adapter interface and fake adapter.
5. Add annual checkout intent and idempotency.
6. Add webhook event ledger and annual payment capture activation.
7. Add UI annual checkout and polling flow.
8. Add invoice/payment history.
9. Run test-mode end-to-end Razorpay QA.
10. Add monthly subscriptions only after the annual webhook/state path is proven.

Required review tightenings from the design gate:

- expired Razorpay Orders must be recreated on retry;
- failed upgrade checkout must preserve the current paid plan;
- active founding grants must coexist safely with paid subscriptions;
- webhook routes must bypass user JWT auth and rely on Razorpay signature verification;
- webhook deduplication must use the Razorpay `X-Razorpay-Event-Id` header as the canonical event ID;
- Razorpay secrets belong in server settings, while billing config holds non-secret constants;
- webhook repair must work from provider payment/order/subscription IDs if delivery is exhausted;
- annual renewal messaging should use upcoming workspace value when available without creating vertical billing coupling.

## Review Notes

This requirements set intentionally treats annual payments as the first paid path. That is not because monthly is unimportant. It is because annual Orders reduce recurring mandate friction, simplify first money QA, and match Indian professional buying behavior better for the first release.

The system must be ready for future scale, but the first release should not pay the complexity cost of SQS, Redis, self-serve refunds, or provider abstraction beyond a clean adapter boundary until real traffic proves the need.
