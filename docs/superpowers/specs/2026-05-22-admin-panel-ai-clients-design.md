# Admin Panel And AI Clients Design

## Context

FlowSync has two applications:

- `flowsync-api`: Rails 7.2 JSON API with Devise JWT auth, Pundit policies, JSONAPI serializers, and RSpec coverage.
- `flowsync-web`: Vite React TypeScript app with React Router, Redux Toolkit Query, shared UI primitives, and feature modules.

The current API has no admin role. Users can access only their own data through Pundit scopes. Categories are split between system templates (`user_id: nil`) and user-owned copies seeded at registration. Cash-flow predictions are hardcoded to Anthropic through `Ai::CashFlowPredictorService` and `ANTHROPIC_API_KEY`.

Relevant existing areas:

- API auth and user serialization: `app/controllers/api/v1/auth`, `app/models/user.rb`, `app/serializers/api/v1/user_serializer.rb`
- API authorization: `app/controllers/api/v1/base_controller.rb`, `app/policies`
- Categories: `app/models/category.rb`, `app/controllers/api/v1/categories_controller.rb`
- AI prediction: `app/services/ai/cash_flow_predictor_service.rb`, `app/jobs/ai_predict_job.rb`
- Web routing/layout/auth: `src/router.tsx`, `src/layouts`, `src/features/auth`
- Web API modules: `src/store/baseApi.ts`, `src/features/*/*Api.ts`

## Goals

Add an admin panel that lets admin users:

1. Manage users: list/search/filter, edit profile fields, plan, and role, block and unblock users.
2. Manage system category templates and explicitly sync template changes to existing users' system category copies.
3. Add and configure AI clients for Anthropic, OpenAI, and OpenAI-compatible endpoints.

The first version uses one globally active AI client for all predictions. Other AI clients may be stored as inactive configurations.

## Non-Goals

- No user deletion in the first version.
- No editing of per-user custom categories from the admin panel.
- No per-user or per-plan AI client routing.
- No admin-editable prompt templates.
- No separate frontend application for admin.
- No JWT revocation sweep when a user is blocked; blocked users are denied by API checks on each authenticated request.

## Chosen Approach

Use a dedicated admin API namespace and a dedicated admin layout inside the existing React app.

Backend endpoints live under `/api/v1/admin/*` and share Devise JWT authentication with the existing app. An admin base controller enforces `current_user.admin?` before admin actions run.

Frontend admin routes live under `/admin/*`, use a separate `AdminLayout`, and are guarded by an `AdminProtectedRoute`. Frontend role checks improve navigation and UX, while backend authorization remains the source of truth.

This keeps user-facing API behavior separate from operational admin behavior and matches the existing Rails API plus React feature-module architecture.

## Data Model

### Users

Add fields to `users`:

- `role`: enum with `user` and `admin`, default `user`.
- `blocked_at`: nullable datetime.

Model helpers:

- `admin?` comes from the enum.
- `blocked?` returns whether `blocked_at` is present.

Admin safety rules:

- Reject blocking the last active admin.
- Reject demoting the last active admin.
- Avoid allowing an admin to lock the system out of all active admins.

Initial admin provisioning:

- Add a one-off rake task, for example `admin:promote[email]`, that promotes an existing user to `admin`.
- The task must refuse blank emails, fail clearly when the user does not exist, clear `blocked_at` only when an explicit task option requests it, and print no secrets.
- Seeds must not silently create production admins.
- Document this task in the implementation notes so the first admin can be provisioned after deployment without direct database edits.

Plan editing must update subscription-backed feature access. The admin user update action treats `plan` as a subscription change and updates both `users.plan` and the user's `subscription.plan` in one database transaction. If the subscription record is missing, the action creates it with `status: active` before applying the plan. Reports, predictions, and scheduled prediction jobs must observe the updated subscription plan immediately. Request specs must cover that changing a user's plan through admin endpoints changes prediction/report access.

### Categories

Add a stable `slug` to `categories`.

System category admin endpoints operate only on template categories where `user_id: nil` and `is_system: true`.

The sync operation updates or creates users' system category copies by matching `slug`, not display name. This keeps sync reliable when a category is renamed. Custom user categories remain untouched.

Migration and backfill rules:

- Add nullable `slug` first, backfill, then enforce non-null where needed.
- Generate slugs for existing system templates from their current names, resolving collisions deterministically.
- Backfill existing user system copies by matching unique legacy template name first. Use `kind` only as a secondary disambiguator because current registration copied `name`, `icon`, `color`, and `is_system`, but did not copy `kind`; existing income and transfer copies may therefore incorrectly have the default `expense` kind.
- During backfill, update matched user system copies with both `slug` and `kind` from the template.
- Future registration copies `name`, `slug`, `icon`, `color`, and `kind` from each system template.
- Add database uniqueness for template slugs where `user_id IS NULL`.
- Add database uniqueness for per-user slugs where `user_id IS NOT NULL`.
- Keep the existing per-user name uniqueness unless implementation discovers it conflicts with valid legacy data.

Template deletion semantics:

- First version should avoid destructive propagation to user category copies.
- Deleting a system template is allowed only when no synced user copies exist for its `slug`.
- If synced user copies exist, the API returns `422` with guidance to keep the template. A future archived/hidden state can be designed separately if needed.
- Sync never deletes user copies. It updates or creates copies for active templates only.

### AI Clients

Add `AiClient` with:

- `name`
- `provider`: enum `anthropic`, `openai`, `openai_compatible`
- `model`
- `base_url`
- encrypted `api_key`
- `enabled`
- `active`
- `max_tokens`
- `temperature`
- `timeout_seconds`

Rules:

- Raw `api_key` is accepted on create/update but never returned by the API.
- API responses expose `api_key_present` and `api_key_mask`.
- `api_key_mask` is deterministic: return `null` when no key is stored; otherwise return the first three visible characters, `...`, and the last four visible characters when the key is at least eight characters long. For shorter keys, return `...` plus the last two characters.
- On create, `api_key` is required. On update, omitted, `null`, or blank `api_key` preserves the current encrypted key. A nonblank `api_key` replaces it. Clearing keys is out of scope for the first version; disabling or deleting the client should be used instead.
- Only one client may be active globally.
- Activating a client is transactional: deactivate all others and activate the selected enabled client.
- Enforce the single active client rule with a partial unique database index on `active = true`, not only model validations.
- Activation uses a transaction and locks AI client rows before changing active flags.
- Enforce `active` implies `enabled` at the model/API level and with a database check constraint that rejects `active = true AND enabled = false`.
- Disabling an active client is rejected with `422`; the admin must activate another client or deactivate/delete behavior must be designed separately.
- Deleting the active client is blocked unless another client is activated first.
- `openai_compatible` requires `base_url`; Anthropic and OpenAI may leave it blank unless an override is needed.
- Defaults and bounds:
  - `max_tokens`: default `1024`, integer range `1..8192`.
  - `temperature`: default `0.2`, decimal range `0.0..2.0`.
  - `timeout_seconds`: default `30`, integer range `1..60`.

`base_url` validation is required to reduce SSRF risk:

- In production, only `https` URLs are allowed.
- URLs may not contain credentials.
- URLs may not use IP literals.
- URLs may not resolve to localhost, loopback, link-local, private, multicast, reserved, unspecified, or cloud metadata IP ranges.
- URLs are normalized before storage.
- An optional environment allowlist may further restrict allowed hosts.
- Specs must cover rejected local/private/metadata URLs.
- The adapter must re-resolve and revalidate the target host immediately before each provider request, not only when saving the `AiClient`.
- Redirects are disabled by default. If redirects are enabled later, every redirect target must be revalidated before following it.
- DNS rebinding risk is mitigated by per-request resolution and validation; production deployments may additionally require the host allowlist for compatible endpoints.

## Backend API

Admin users:

```text
GET    /api/v1/admin/users
GET    /api/v1/admin/users/:id
PATCH  /api/v1/admin/users/:id
POST   /api/v1/admin/users/:id/block
POST   /api/v1/admin/users/:id/unblock
```

`GET /users` supports:

- `q`
- `role`
- `plan`
- `blocked`
- `page`
- `per_page`

Editable user fields:

- `full_name`
- `email`
- `phone`
- `plan`
- `role`

Admin categories:

```text
GET    /api/v1/admin/categories
POST   /api/v1/admin/categories
PATCH  /api/v1/admin/categories/:id
DELETE /api/v1/admin/categories/:id
POST   /api/v1/admin/categories/sync
```

Category fields:

- `name`
- `slug`
- `icon`
- `color`
- `kind`

Admin AI clients:

```text
GET    /api/v1/admin/ai_clients
POST   /api/v1/admin/ai_clients
GET    /api/v1/admin/ai_clients/:id
PATCH  /api/v1/admin/ai_clients/:id
DELETE /api/v1/admin/ai_clients/:id
POST   /api/v1/admin/ai_clients/:id/activate
POST   /api/v1/admin/ai_clients/:id/test
```

`test` sends a minimal provider-specific request and returns a short success or failure response without storing provider output or logging secrets.

Admin API responses use the same JSONAPI serializer shape as existing endpoints:

- Collection responses return `{ data: [...], meta: { total, page, per_page, total_pages } }`.
- Detail and mutation responses return `{ data: { id, type, attributes } }`.
- Create and update payloads are nested by resource name, for example `{ "user": { ... } }`, `{ "category": { ... } }`, and `{ "ai_client": { ... } }`.
- Default ordering:
  - users: `created_at desc`
  - categories: `kind asc`, then `name asc`
  - AI clients: `active desc`, then `updated_at desc`
- Filter values must match existing enum values for role, plan, kind, and provider. `blocked` accepts `true` or `false`.

Admin user attributes include `full_name`, `email`, `phone`, `plan`, `role`, `blocked_at`, `confirmed`, `created_at`, and `updated_at`.

Admin category attributes include `name`, `slug`, `icon`, `color`, `kind`, `is_system`, `created_at`, and `updated_at`.

Admin AI client attributes include `name`, `provider`, `model`, `base_url`, `enabled`, `active`, `max_tokens`, `temperature`, `timeout_seconds`, `api_key_present`, `api_key_mask`, `created_at`, and `updated_at`.

## Admin Authorization Pattern

`Api::V1::Admin::BaseController` should inherit from `Api::V1::BaseController` so it keeps authentication, blocked-user rejection, shared error rendering, and pagination helpers.

Admin controllers should still use Pundit explicitly:

- `Admin::BaseController` runs `before_action :require_admin!`.
- `require_admin!` renders `403` unless `current_user.admin?`.
- Admin actions call `authorize [:admin, record]`.
- Admin index actions call `policy_scope([:admin, Model])`.
- Add admin policy classes under `app/policies/admin`.

This keeps the existing `verify_authorized` and `verify_policy_scoped` after-actions active instead of bypassing them.

## Auth And Blocking Behavior

Login must reject blocked users before issuing a JWT. A blocked user receives a neutral auth error response.

Every authenticated API request checks `current_user.blocked?` after authentication. Blocked users receive `403`, including when using an already-issued JWT.

Background jobs must also respect blocking:

- `AiPredictAllJob` selects only unblocked users.
- `AiPredictJob` returns without calling AI services if the target user is blocked.
- Job specs must prove blocked users do not enqueue scheduled prediction jobs and direct blocked-user jobs make no AI call.

Admin endpoints require both:

- authenticated user
- `current_user.admin?`

Regular authenticated users receive `403` for admin endpoints.

Implement login blocking with Devise-safe hooks:

- Override `User#active_for_authentication?` to return `false` for blocked users.
- Override `User#inactive_message` with a neutral inactive message.
- Add or adjust request specs to prove no JWT is returned for blocked login attempts.
- Add `before_action :reject_blocked_user!` after `authenticate_user!` in the API base controller for authenticated requests.
- Public auth registration, public login, logout behavior, health checks, and webhooks should be reviewed explicitly for whether they need this check.

## AI Prediction Flow

`Ai::CashFlowPredictorService` should stop instantiating `Anthropic::Client` directly.

New flow:

1. Build the existing cash-flow prompt.
2. Load the active enabled `AiClient`.
3. Dispatch to a provider adapter.
4. Adapter returns response text.
5. Existing JSON parser parses prediction data.
6. Prediction update and alert behavior remain the same.

Adapters use Faraday. Do not add provider SDK gems in the first version.

- Anthropic adapter:
  - Base URL: `https://api.anthropic.com` unless an admin override is configured.
  - Path: `POST /v1/messages`.
  - Headers: `x-api-key`, `anthropic-version`, `content-type`.
  - Payload: `model`, `max_tokens`, `temperature`, `messages: [{ role: "user", content: prompt }]`.
  - Text extraction: first text block in `content`.
- OpenAI adapter:
  - Base URL: `https://api.openai.com` unless an admin override is configured.
  - Path: `POST /v1/chat/completions`.
  - Headers: `Authorization: Bearer <api_key>`, `content-type`.
  - Payload: `model`, `max_tokens`, `temperature`, `messages: [{ role: "user", content: prompt }]`.
  - Text extraction: `choices[0].message.content`.
- OpenAI-compatible adapter:
  - Base URL: required `base_url`.
  - Path: `POST /v1/chat/completions` relative to the normalized base URL.
  - Headers, payload, and text extraction match OpenAI.

Timeout and retry behavior:

- Use `timeout_seconds` for Faraday open/read timeout.
- Retry only transient network failures and 429/5xx responses with the existing `faraday-retry` dependency.
- Do not retry 400/401/403 validation or authentication errors.
- Map provider failures to a sanitized internal error that excludes API keys, request headers, and full provider response bodies.
- Define explicit AI service error classes:
  - `Ai::RetryableProviderError` for timeouts, connection failures, 429, and 5xx.
  - `Ai::NonRetryableProviderError` for 400, 401, 403, unsupported provider configuration, missing active client, and invalid JSON.
- `AiPredictJob` should retry only `Ai::RetryableProviderError` with the existing polynomial backoff behavior.
- `AiPredictJob` should discard or log-and-return for `Ai::NonRetryableProviderError` so invalid credentials, bad requests, missing configuration, and invalid JSON do not burn retries.
- Generic unexpected errors may still use the existing retry policy if implementation keeps a broad fallback, but expected AI failures must use the typed classes above.

Prediction failure behavior:

- Do not create a `Prediction` record until after the AI response has been parsed successfully.
- If no active enabled AI client exists, if the provider request fails, or if JSON parsing fails, raise a controlled service error and leave no permanent `processing` prediction behind.
- The existing `Prediction` enum does not need a `failed` state in the first version.
- Specs must cover missing active client, provider failure, invalid JSON, and successful prediction creation.

## Frontend Design

Routes:

```text
/admin
/admin/users
/admin/categories
/admin/ai-clients
```

Admin layout:

- Separate `AdminLayout` with compact sidebar.
- Navigation items: `Users`, `Categories`, `AI Clients`, `Back to app`.
- User-facing sidebar may show an `Admin` entry only for `currentUser.role === 'admin'`.

Route guard:

- `AdminProtectedRoute` checks auth and `role === 'admin'`.
- Non-admin users are redirected to `/dashboard` or shown `NotFoundPage`.
- Backend authorization remains authoritative.

Admin users page:

- Table columns: name/email, role, plan, status, created date, actions.
- Filters: search, role, plan, blocked status.
- Detail or edit panel for `full_name`, `email`, `phone`, `plan`, `role`.
- Block and unblock actions require confirmation.
- UI clearly surfaces risky admin changes and backend rejection for last-active-admin protections.

Admin categories page:

- Dense system-category table grouped or filtered by `kind`.
- Form fields: `name`, `slug`, `icon`, `color`, `kind`.
- `Sync to users` is an explicit action with confirmation.
- Custom user categories are not shown in the first version.

Admin AI clients page:

- Table columns: name, provider, model, base URL, enabled, active, key status, updated date.
- Create/edit form validates provider-specific requirements.
- `api_key` field is blank on edit; leaving it blank keeps the existing key.
- Actions: enable/disable, activate, test, delete.
- Active client is visually marked.
- Activate is disabled for disabled clients.

RTK Query additions:

- `src/features/admin/adminUsersApi.ts`
- `src/features/admin/adminCategoriesApi.ts`
- `src/features/admin/adminAiClientsApi.ts`

Add API cache tags:

- `AdminUser`
- `AdminCategory`
- `AiClient`

Update shared types:

- `User` includes `role` and `blocked_at`.
- Add `AiClient` type.
- Add admin request/response types where useful.

## Error Handling

Use the existing JSON error shape.

Expected responses:

- `401`: unauthenticated.
- `403`: authenticated but blocked, non-admin, or forbidden admin action.
- `404`: record not found.
- `422`: validation error.
- `502` or `422`: AI provider test failed, with sanitized provider error detail.

Do not log:

- AI API keys.
- Authorization headers.
- Full provider responses if they might include secrets or sensitive data.

## Testing

Backend:

- Request specs for all admin controllers:
  - admin allowed
  - regular user forbidden
  - blocked user forbidden
  - unauthenticated denied
  - validation failures
- Model specs:
  - `User` role and blocking helpers
  - `Category` slug validation and sync identity behavior
  - `AiClient` validations, encryption behavior, masked key behavior, and active-client constraints
- Service specs:
  - AI provider adapters
  - predictor service routes through active client
  - missing active client behavior
- Auth request specs:
  - blocked user cannot log in
  - blocked user with existing token receives `403`

Frontend:

- Admin route guard tests.
- Admin users page filters and block/unblock confirmation tests.
- Admin categories form and sync confirmation tests.
- Admin AI clients form validation, masked key behavior, activate/test/delete actions.

Recommended verification:

```bash
cd flowsync-api && make test
cd flowsync-api && make lint
cd flowsync-web && docker compose run --rm web npx vitest run
cd flowsync-web && docker compose run --rm web npm run lint
```

Docker equivalents may be used where local dependencies require them.

## Implementation Sequencing

1. Backend auth foundation: user role, blocking, serializer/type contract.
2. Backend admin namespace and users endpoints.
3. Backend category slug and admin category sync.
4. Backend AI client model, adapters, and predictor routing.
5. Frontend admin route guard and layout.
6. Frontend admin users page.
7. Frontend admin categories page.
8. Frontend admin AI clients page.
9. Full regression and lint pass.

Each step should include focused tests before moving to the next broad area.
