# Admin Dashboard Design

## Context

FlowSync already has an admin surface across both applications:

- `flowsync-api` exposes `/api/v1/admin/users`, `/api/v1/admin/categories`, and `/api/v1/admin/ai_clients`.
- Admin API controllers inherit from `Api::V1::Admin::BaseController`, which requires Devise JWT authentication and `current_user.admin?`.
- Admin actions use Pundit namespace policies and JSON:API-style serializers.
- `flowsync-web` has a separate `/admin/*` route group, `AdminProtectedRoute`, `AdminLayout`, and admin pages for users, categories, and AI clients.
- `/admin` currently redirects to `/admin/users`; there is no admin dashboard endpoint or page.

The first dashboard version should provide a small operational overview for admins. It is not a business analytics dashboard and should not add graphs, trends, or attention lists yet.

## Goals

Add an admin dashboard at `/admin` that shows these operational cards:

1. Total users.
2. Active users.
3. Blocked users.
4. Connected accounts.
5. Accounts needing sync.
6. Uncategorized transactions.
7. Active AI client.

The dashboard must load with one backend request and must use the existing admin authentication and authorization patterns.

## Non-Goals

- No time-series charts or trend comparisons.
- No recent-user, blocked-user, stale-account, prediction, or report lists.
- No business analytics such as conversion, revenue, churn, or plan growth.
- No filtering, date range selection, or export.
- No new analytics tables or background aggregation jobs.
- No changes to existing user/category/AI-client management behavior.

## Chosen Approach

Add one read-only endpoint:

```text
GET /api/v1/admin/dashboard
```

The endpoint returns a single JSON:API resource with live aggregate counts. The React admin dashboard consumes this endpoint through RTK Query and renders the seven cards.

This keeps the MVP small, avoids paginated-resource workarounds in the frontend, and creates an explicit contract for admin operational metrics.

## Backend Design

### Route And Controller

Add a singular admin dashboard route under `api/v1/admin`.

The controller should be `Api::V1::Admin::DashboardController#show` and inherit from `Api::V1::Admin::BaseController`.

The action should:

1. Authorize admin dashboard access with Pundit so `verify_authorized` passes.
2. Call a service object for the aggregate data.
3. Render a JSON:API-style resource.

### Authorization

Add an admin dashboard policy, for example `Admin::DashboardPolicy`, with `show?` allowed for admins.

The policy should follow the existing admin policy style: backend authorization remains the source of truth, while the frontend route guard is only a UX layer.

### Aggregation Service

Add `Admin::DashboardStatsService`.

The service returns a plain hash with:

```ruby
{
  total_users:,
  active_users:,
  blocked_users:,
  connected_accounts:,
  accounts_needing_sync:,
  uncategorized_transactions:,
  active_ai_client:
}
```

Metric definitions:

- `total_users`: `User.count`
- `active_users`: `User.where(blocked_at: nil).count`
- `blocked_users`: `User.where.not(blocked_at: nil).count`
- `connected_accounts`: `Account.count`
- `accounts_needing_sync`: `Account.needs_sync.count`
- `uncategorized_transactions`: `Transaction.uncategorized.count`
- `active_ai_client`: `AiClient.active_enabled`

`active_users` intentionally means "not blocked" for this MVP. It does not attempt to infer recent activity.

### Response Shape

Return one JSON:API resource:

```json
{
  "data": {
    "id": "dashboard",
    "type": "admin_dashboard",
    "attributes": {
      "total_users": 10,
      "active_users": 9,
      "blocked_users": 1,
      "connected_accounts": 4,
      "accounts_needing_sync": 2,
      "uncategorized_transactions": 8,
      "active_ai_client": {
        "id": "1",
        "name": "Production OpenAI",
        "provider": "openai",
        "model": "gpt-4.1-mini",
        "enabled": true
      }
    }
  }
}
```

When no active enabled AI client exists, `active_ai_client` is `null`.

### Serializer

Use `Api::V1::Admin::DashboardSerializer` or an equivalently small presenter matching the existing JSON:API response shape. The active AI client payload must not expose API keys or key masks; the dashboard only needs `id`, `name`, `provider`, `model`, and `enabled`.

### Performance

The MVP uses live `COUNT` queries. Do not introduce cached aggregates or background jobs.

If implementation reveals slow queries in tests or local profiling, add focused database indexes only where needed for these counts. Do not broaden the scope into an analytics subsystem.

## Frontend Design

### Route

Change the admin route group so `/admin` renders the dashboard page instead of redirecting to `/admin/users`.

An additional `/admin/dashboard` alias is optional, but not required for the MVP.

### API Module

Add `src/features/admin/adminDashboardApi.ts`.

It should inject `getAdminDashboard` into `baseApi` and call:

```text
admin/dashboard
```

Add a cache tag such as `AdminDashboard` only if the implementation needs explicit invalidation. Otherwise the default RTK Query caching is enough because this MVP has no dashboard mutations.

### Page

Add `src/features/admin/AdminDashboardPage.tsx`.

The page should:

- Use `useGetAdminDashboardQuery`.
- Render seven cards in a responsive grid.
- Match the existing admin visual style: compact, utilitarian, Tailwind-based, and consistent with `AdminLayout`.
- Show `0` as a valid value.
- Show a loading state while the query is pending.
- Show a compact error state when the query fails.
- Show `Not configured` for the active AI client card when `active_ai_client` is `null`.

### Layout Navigation

Add a first nav item in `AdminLayout`:

```text
Dashboard -> /admin
```

Use a dashboard icon from `lucide-react`, such as `LayoutDashboard`.

Keep the existing Users, Categories, and AI Clients links.

## Testing Design

### Backend Tests

Add a request spec for `GET /api/v1/admin/dashboard` covering:

- unauthenticated request returns `401`;
- non-admin user returns `403`;
- blocked admin returns `403`;
- admin request returns `200`;
- response shape includes the seven expected attributes;
- counts match seeded users, accounts, accounts needing sync, and uncategorized transactions;
- active AI client is serialized when present;
- active AI client is `null` when no active enabled client exists.

Add a service spec for `Admin::DashboardStatsService` if the aggregation logic is not trivially covered by the request spec. Prefer a service spec because it keeps count semantics easy to verify without routing/auth setup.

### Frontend Tests

Add `AdminDashboardPage.test.tsx` covering:

- loading state;
- success state with all seven cards;
- `0` count rendering;
- `Not configured` when no active AI client exists;
- error state.

Update admin routing/layout coverage only if the existing tests fail or if there is already a nearby route/layout test pattern to extend. At minimum, the implementation should verify that `AdminLayout` includes the Dashboard nav item.

## Error Handling

The endpoint is read-only. If aggregation fails unexpectedly, return the standard Rails 500 behavior and let the frontend show its generic error state.

Partial dashboard data is out of scope for the MVP. The API either returns the complete resource or an error response.

## Implementation Notes

Expected backend files:

- `config/routes.rb`
- `app/controllers/api/v1/admin/dashboard_controller.rb`
- `app/policies/admin/dashboard_policy.rb`
- `app/services/admin/dashboard_stats_service.rb`
- `app/serializers/api/v1/admin/dashboard_serializer.rb` or an equivalent admin presenter
- request and service specs under `spec/`

Expected frontend files:

- `src/router.tsx`
- `src/layouts/AdminLayout.tsx`
- `src/features/admin/adminDashboardApi.ts`
- `src/features/admin/AdminDashboardPage.tsx`
- `src/features/admin/AdminDashboardPage.test.tsx`

## Open Decisions

None for the MVP.
