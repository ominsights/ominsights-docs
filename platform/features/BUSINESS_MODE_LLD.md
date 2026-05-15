# Business Mode LLD

Status: implementation LLD for Phase 2.5A/B/C
Last updated: 2026-05-07
Scope: Business Service entitlement foundation, OmInsights UI usage surfaces, and Pre-CE AI operation budget hooks. Razorpay live-money credentials remain out of scope.

## 1. Boundary

Business Service owns plan catalog, subscription state, access grants, usage ledger, entitlement decisions, and user-facing subscription APIs. OmInsights UI renders Business Service snapshots; it must not compute trusted access locally. Pre-CE hardening adds Business Service token-budget and cost-recording hooks for future CE/MCP matter operations; CE/MCP still cannot write authoritative subscription or matter state.

All user-facing decisions derive `business_id` from auth state. Existing `Business.plan` remains as a legacy fallback only.

## 2. Data Models

```python
class PlanConfig(BaseModel):
    plan_code: PlanCode
    display_name: str
    price_monthly_inr: int | None = None
    price_annual_inr: int | None = None
    limits: dict[str, int | bool]
    rate_limits: dict[str, int]
    action_keys: list[ActionKey]
    cost_unit_weights: dict[str, int]
    sort_order: int
    is_active: bool = True
    created_at: datetime
    updated_at: datetime
```

Collection: `plan_configs`. Purpose: versionable plan definition loaded from MongoDB with hardcoded fallback.

```python
class SubscriptionRecord(BaseModel):
    business_id: str
    plan_code: PlanCode
    status: SubscriptionStatus
    period_start: datetime | None = None
    period_end: datetime | None = None
    grace_ends_at: datetime | None = None
    created_by: str | None = None
    seats: int = 1
    provider: str | None = None
    provider_subscription_id: str | None = None
    created_at: datetime
    updated_at: datetime
```

Collection: `subscriptions`. Purpose: lifecycle record for paid or manually assigned access.

```python
class AccessGrant(BaseModel):
    grant_id: str
    business_id: str
    grant_type: GrantType
    plan_code: PlanCode
    starts_at: datetime
    expires_at: datetime
    granted_by: str
    granted_to_user_id: str | None = None
    reason: str | None = None
    revoked_at: datetime | None = None
    created_at: datetime
    updated_at: datetime
```

Collection: `access_grants`. Purpose: beta, trial, founding, coupon, or support override. `granted_to_user_id = None` means business-wide.

```python
class UsageEvent(BaseModel):
    event_id: str
    business_id: str
    user_id: str | None = None
    action_key: ActionKey
    cost_units: int
    cycle_key: str
    occurred_at: datetime
    metadata: dict[str, Any] = {}
```

Collection: `usage_events`. Purpose: immutable ledger for support, billing analysis, and future per-user accounting.

```python
class UsageSummary(BaseModel):
    business_id: str
    cycle_key: str
    counters: dict[str, int]
    cost_units: dict[str, int]
    created_at: datetime
    updated_at: datetime
```

Collection: `usage_summaries`. Purpose: fast per-cycle rollup for entitlement checks and UI meters.

```python
class RateLimitDecision(BaseModel):
    allowed: bool
    scope: str
    limit: int
    used: int
    retry_after_seconds: int
    current_plan: PlanCode
```

Collection: `rate_limit_windows`. Purpose: one-minute burst control by plan and subject. This is Mongo-backed for Phase 2.5 and repository-isolated so it can move to Redis without changing route guards.

```python
class EntitlementSnapshot(BaseModel):
    business_id: str
    effective_plan: PlanCode
    status: SubscriptionStatus
    limits: dict[str, int | bool]
    usage: dict[str, UsageLimit]
    active_grant: AccessGrant | None = None
    subscription: SubscriptionRecord | None = None
    user_role: str = "owner"
```

Computed only. Purpose: current access state for UI and guards.

## 3. RBAC Extension Points

- `SubscriptionRecord.seats` is the MVP placeholder for future team seats.
- `UsageEvent.user_id` is captured now so per-user usage and abuse checks do not require schema migration.
- `AccessGrant.granted_to_user_id` is nullable now; later it enables per-user trials or coupons.
- `EntitlementSnapshot.user_role` defaults to `owner`; later it filters action keys by permission.
- Service interfaces accept optional `user_id` and `user_role`, but Phase 2.5 does not enforce RBAC roles.

## 4. Subscription State Machine

```text
free -> active       payment or access grant
active -> past_due   payment failed
active -> cancelled  user cancelled, access until period_end
past_due -> active   retry success
past_due -> expired  grace ended
cancelled -> expired period ended
expired -> active    new payment or access grant
expired -> free      no action
```

`past_due` remains usable until `grace_ends_at`. `cancelled` remains usable until `period_end`.

## 5. Entitlement Resolution

Priority:

1. Active non-revoked `AccessGrant` with current time inside `[starts_at, expires_at)`.
2. Usable `SubscriptionRecord`: `active`, `past_due` inside grace, or `cancelled` before period end.
3. Legacy `Business.plan`, only as migration fallback.
4. Default `free`.

If two active grants exist, the higher plan wins; equal plans use the later expiry.

## 6. Action Keys

```text
query
create_legal_matter
generate_hearing_packet
export_matter_packet
upload_document
publish_custom_tool
create_kb_entry
link_matter_document
```

Unknown action keys are denied by default.

## 7. Plan Catalog

Business Service loads `plan_configs` from MongoDB. If the collection is empty or unhealthy, it uses the code fallback catalog. Values are not duplicated in routes or Angular.

Plan codes:

```text
free, starter, professional, chambers, enterprise
```

Enterprise uses `-1` for custom/unlimited numeric limits.

Rate limits are part of the plan catalog: Free `10/30`, Starter `20/60`, Professional `30/100`, Chambers `60/200`, Enterprise `120/500` for query/general-per-minute buckets.

## 8. Limits And Counters

Action-to-limit mapping:

| Action | Limit | Counter source |
|--------|-------|----------------|
| `query` | `ai_actions_daily` for Free, else `ai_actions_monthly` | usage summary |
| `create_legal_matter` | `active_matters` | legal matter collection |
| `generate_hearing_packet` | `hearing_packets_monthly` | usage summary |
| `export_matter_packet` | `ai_export_monthly` | usage summary |
| `upload_document` | `linked_documents` and `storage_bytes` | document collection plus optional upload size |
| `publish_custom_tool` | `custom_tools` | MCP tool collection |
| `create_kb_entry` | `kb_entries` | KB collection |
| `link_matter_document` | `linked_documents` | matter link count |

`used == limit` means the next creation action is denied. `limit == -1` means unlimited.

Cycle strategy:
- Free `query` usage uses a daily `YYYY-MM-DD` cycle and UI copy must say it resets daily.
- Paid action counters use monthly `YYYY-MM` cycles until Razorpay billing dates are live.
- Payment integration must move paid counters to subscription-period cycles, not calendar-month guesses.
- Every `UsageLimit` returned to UI includes `cycle_scope` and `reset_label`; Angular displays that label instead of inferring reset timing.

Custom tool count is cached in `business_mode_resource_counts` for a short TTL before reading `mcp-server.tools` again. This keeps the subscription snapshot from depending on a cross-database count for every page load while preserving the MCP-owned tool source of truth.

## 8.1 AI Matter Operation Budgets

Pre-CE Legal matter operations derive a token budget from trusted backend plan state before a future CE request is created. Current budget values live in the Legal service as the Phase 3 contract seed:

| Plan | Readiness augmentation | Obligation extraction |
|------|------------------------|-----------------------|
| Free | 4,000 | 2,000 |
| Starter | 8,000 | 4,000 |
| Professional | 16,000 | 8,000 |
| Chambers | 32,000 | 16,000 |
| Enterprise | unlimited (`-1`) | unlimited (`-1`) |

Rules:
- The UI never chooses token budgets.
- Business Service derives the budget from the effective plan and action, then passes it to CE as operation metadata when CE augmentation ships.
- CE must respect the budget and degrade to partial/full deterministic output if budget is exhausted or unavailable.
- Actual token usage, model metadata, candidate counts, validation outcomes, and degradation state are recorded on the Legal AI extraction run.
- When CE endpoints become user-facing paid actions, add explicit Business Mode action keys such as `readiness_augmentation` and `obligation_extraction`, assign cost-unit weights in plan config, check entitlement before the CE call, and record `UsageEvent.cost_units` only after Business Service validates or safely degrades the result.
- Business Mode remains the cost ledger. CE/MCP may report token usage, but they do not decide entitlement, billing status, or whether a Legal candidate persists.

## 8.2 Burst Rate Limits

Entitlement checks also increment a per-minute rate window after quota approval and before expensive work. Query actions use the `query_per_minute` bucket; other entitled actions use `general_per_minute`.

Rate-limit denial shape:

```json
{
  "code": "RATE_LIMIT_REACHED",
  "message": "Too many requests in a short time. Please wait a moment and try again.",
  "scope": "query",
  "current_plan": "free",
  "rate_limit": { "used": 11, "limit": 10, "retry_after_seconds": 42 }
}
```

This is not a replacement for monthly/daily quotas. It prevents burst abuse and accidental rapid repeat clicks while preserving paid entitlements.

## 9. Downgrade Contract

Downgrade never deletes data.

- Over-limit matters become `status = "inactive_over_limit"` and read-only.
- KB entries above limit become inactive/read-only.
- Documents remain readable and exportable.
- AI-generated outputs already created remain readable.
- New paid actions are blocked until plan is restored or usage is within limits.

Phase 2.5 implements backend primitives and tests the no-delete rule. The user-choice reactivation UX is a later flow.

Downgrade-safe status convention:
- `active`: normal and within current plan limits.
- `inactive_over_limit`: system-created read-only state caused by downgrade or grant expiry.
- `archived`: future user-created inactive state.
- `deleted`: future user-created soft delete only.

System-initiated plan changes must never mark records deleted or physically remove user data.

## 10. Backend Package And Known Architecture Debt

All new code lives under:

```text
om-insights-business-service/api/v1/business_mode/
```

Files:

```text
enums.py
models.py
config.py
repositories.py
plan_service.py
usage_service.py
entitlement_service.py
subscription_service.py
guards.py
rate_limit_service.py
dependencies.py
router.py
```

This is a conscious Phase 2.5 feature-module package, not the permanent core-layer target. Business Mode is a core platform capability, but it was kept self-contained to avoid spreading entitlement code across many top-level folders before payments are live.

Future target when Razorpay/payment integration ships or another core service needs direct entitlement calls:

```text
services/plan_service.py
services/entitlement_service.py
services/usage_service.py
services/billing_service.py
repositories/subscription_repository.py
repositories/usage_repository.py
models/subscription.py
api/v1/subscription/router.py
```

Feature-bundle rule for this module:
- `get_business_mode_bundle()` may remain while Business Mode services only call each other and routes/verticals call guards.
- Promote key services to `container.py` when PaymentService, RegistrationService, or another core service needs them.
- Keep `@lru_cache` documented as Lambda warm-reuse behavior; clear it if Mongo adapter lifecycle changes.

Scope construction rule:
- Build entitlement scope through `BusinessModeScope.from_user(...)` for core routes.
- Vertical routes that already resolved tenant/user scope may pass verified overrides such as `business_id` and `user_id`.
- Do not manually choose between `sub`, `user_id`, `id`, or role in every gated route; future RBAC/team-seat behavior must change in one place.

Performance note:
- Subscription snapshot assembly reads plan/subscription/grant/usage and resource counts.
- Custom-tool count is TTL-cached; at scale, move all resource counts into event-updated summaries.
- Target snapshot latency is under 100ms. Sustained p95 over 500ms is the trigger to add a precomputed snapshot/cache.
- Before payments, replace cross-collection custom-tool and vertical resource counts with mutation-updated Business Mode summaries.
- MongoDB-backed rate windows are acceptable for beta. Redis/Valkey becomes the target when rate-limit writes show material primary write pressure.

Tool tier mapping rule:
- Business Mode plan codes map to MCP catalog tiers through `PLAN_TO_MCP_TIER` / `mcp_tier_for_plan()`.
- Do not add route-local tier mapping helpers.

## 11. Adding A New Gated Action

Recipe:

1. Add the action to `ActionKey`.
2. Add the matching limit field to plan limits.
3. Add the action-to-limit mapping in `EntitlementService`.
4. Add values for every plan in the catalog and Mongo seed path.
5. Call `check_entitlement()` before expensive work.
6. Call `record_entitled_usage()` only after successful work.
7. Add boundary tests for allowed, exactly-at-limit, over-limit, grant override, and rate-limit behavior.

For proxy routes like `/v1/query`, record usage only after the downstream service succeeds.

Entitlement denial copy is domain-neutral. Business Mode may report the blocked action, plan, limit, usage, and recommended plan, but motivational or vertical-specific copy belongs in the vertical/UI surface that triggered the denial.

## 12. API Contract

```http
GET /v1/businesses/me/plans
GET /v1/businesses/me/subscription
GET /v1/businesses/me/usage
POST /v1/businesses/me/subscription/access-grant
```

Operator grant seeding:

```bash
python -m scripts.seed_business_mode_grants --grant-type beta --plan professional --days 90
python -m scripts.seed_business_mode_grants --grant-type founding --plan professional --days 365 --apply
```

The script is dry-run by default and skips businesses that already have an active equal-or-higher grant.

Denial shape:

```json
{
  "success": false,
  "message": "Your Free plan includes 1 active matter.",
  "error": {
    "code": "BS-ENT-001",
    "message": "Your Free plan includes 1 active matter.",
    "details": {
      "code": "ENTITLEMENT_LIMIT_REACHED",
      "action": "create_legal_matter",
      "current_plan": "free",
      "recommended_plan": "starter",
      "usage": { "used": 1, "limit": 1 }
    }
  }
}
```

Rate-limit denials remain HTTP 429 with `Retry-After` until the shared exception boundary supports response headers for typed domain exceptions.

## 13. UI Contract

Plan & Usage is a Shell workspace view under `features/owner/business-workspace/views/workspace-subscription`. Subscription models and `SubscriptionService` live in `@core`.

Usage meters live under `shared/components/data-display` and display active matters, AI actions, hearing packets, storage, KB entries, custom tools, and exports. Meters show daily/monthly/current reset labels from the API and receive contextual labels from the owning view.

Upgrade prompts live under `shared/components/feedback`. Shared prompt chrome is domain-neutral; vertical routes pass domain-specific context copy when they receive an entitlement denial.

The Dashboard and My Business workspace both link to Plan & Usage. Dashboard plan display reads the Business Mode snapshot instead of trusting legacy `Business.plan`.

`SubscriptionService.planChanged$` is the client-side invalidation event for payment/grant/plan changes. Tool catalog caches must clear when this event fires because tool visibility can depend on plan.

## 14. Razorpay Boundary

Razorpay/webhook code must not create a parallel subscription state machine. Payment success, failure, cancellation, renewal, grace, and expiry must call `SubscriptionService` transition methods and then reuse the same entitlement snapshot flow.

Planned payment layer:
- `PaymentService` owns Razorpay signature verification, checkout creation, webhook parsing, and receipt metadata.
- `BillingService` owns invoices, GST details, refunds, and annual upgrade credits.
- `SubscriptionService` remains the only writer of effective subscription lifecycle state.

## 15. Warm Runtime Cache Characteristic

`get_business_mode_bundle()` uses `@lru_cache`, matching the main app container and vertical-local container pattern. The cached bundle owns repository instances that hold MongoDB collection handles from the shared adapter. This is intentional for Lambda warm reuse. If MongoDB connection lifecycle or reconnect behavior changes, clear this cache or rebuild the bundle during adapter reconfiguration.
