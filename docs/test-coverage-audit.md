# Test Coverage Audit

## Summary

The current suite is a focused RSpec request-spec baseline for the JSON API. It covers authentication registration/login/logout/me, accounts index/create/sync, categories index/delete, predictions latest/generate, subscriptions show/upgrade/cancel, transactions index/update, and one `Transaction` model spec.

There is no SimpleCov setup in `Gemfile`, `spec/spec_helper.rb`, or `spec/rails_helper.rb`, so this audit treats coverage as behavioral confidence rather than a line percentage. The highest-risk gaps are LiqPay webhook handling, subscription/payment services, report APIs and generation, bank sync services/jobs, authorization policy coverage, and model/service behavior that protects tenant isolation and money-related side effects.

## Coverage Matrix

| Domain | Existing Coverage | Missing Scenarios | Risk | Priority |
| --- | --- | --- | --- | --- |
| Authentication and JWT lifecycle | Request specs cover register, validation failure, login success/failure, `GET /auth/me`, logout token revocation. | `PATCH /auth/me`, forbidden profile updates, malformed/expired/revoked token response shape, `JwtDenylist` cleanup job. | Account takeover, stale tokens accepted, profile data contract regressions. | P0 |
| Accounts and bank sync entry points | Request specs cover index scoping, create enqueue, create validation failure, manual sync enqueue, other-user sync blocked by scoped lookup. | Show/update/destroy, immutable bank fields on update, account limit by subscription feature, duplicate bank per user, bank token not serialized, job dispatch to Monobank/PrivatBank, service import behavior. | IDOR, leaked bank credentials, duplicate imports, broken sync. | P0 |
| Transactions and categories | Request specs cover transaction scoping/filtering/pagination/update immutability for amount and category delete/nullify. Model spec covers key transaction validations/scopes. | Transaction show, status/category/uncategorized/sort filters, cross-user category assignment on transaction update, category create/update/show, system category update forbidden, category uniqueness/color validation. | Tenant data leaks, category ownership bypass, broken client filtering. | P0 |
| Subscriptions and payment flow | Request specs cover current subscription, upgrade URL/order id, invalid plan, cancel paid plan, free cancel forbidden. | `InitiateUpgradeService`, `CancelService`, same-plan upgrade, order persistence, LiqPay payload/signature details, user/subscription plan sync after payment. | Billing errors, incorrect feature access, failed or duplicate upgrades. | P0 |
| LiqPay webhook processing | No request or service specs. | Valid signature, invalid signature, decoded payload, successful `success`/`subscribed` activation, non-success statuses, unknown order id, unknown plan description. | Unauthorized payment activation or paid users not activated. | P0 |
| Predictions and AI jobs/services | Request specs cover latest existing/missing/free-plan gate and generate enqueue. | Index/show tenant scoping, pagination, plan gate on every action, `AiPredictJob`, `AiPredictAllJob`, `CashFlowPredictorService` parsing/status/alert/error behavior. | Paid feature regressions, external AI failures, incorrect risk alerts. | P1 |
| Reports and report generation | No specs. | Reports index/show/create, Pro-only gate, tenant isolation, request validation, `ReportGenJob`, `ReportGeneratorService` CSV/PDF selection, upload success/failure cleanup. | Broken paid reports, leaked report URLs, failed async status handling. | P1 |
| Authorization policies and tenant isolation | Tenant isolation is indirectly covered in several request specs. No policy specs. | Direct specs for account/category/prediction/subscription/transaction/user policies and scopes. | Security rules regress without obvious request-spec signal. | P0 |
| Background jobs | Request specs assert selected enqueues. No job specs. | Bank sync dispatch, all-account sync selection, prediction fanout, report failure status, JWT denylist cleanup. | Scheduled work silently stops or calls wrong services. | P1 |
| Serializers and API response contracts | Request specs assert selected response attributes and meta. | Sensitive-field exclusions, relationship shape, computed attributes such as `sync_status`, `deletable`, `risk_percent`, `ready`, `features`, `expired`, `amount_abs`, `categorized`. | Client breakage or exposure of sensitive data. | P2 |
| Test infrastructure | RSpec, FactoryBot, DatabaseCleaner, auth/json helpers, Shoulda Matchers exist. | External-service stubbing helpers, ActiveJob adapter consistency, time helpers, request shared examples, later SimpleCov baseline. | Harder to add deterministic service/job specs. | P2 |

## Prioritized Backlog

### P0

#### 1. LiqPay webhook request specs

- `priority`: P0
- `domain`: LiqPay webhook processing
- `recommended_spec_file`: `spec/requests/api/v1/webhooks/liqpay_spec.rb`
- `scenarios`: accepts a valid signed payload and calls `Subscriptions::ProcessLiqpayWebhookService`; rejects an invalid signature with 403; does not require JWT auth; handles malformed or missing `data`/`signature` predictably; verifies signature generation uses `LIQPAY_PRIVATE_KEY`.
- `risk`: Invalid webhooks could activate paid subscriptions, or valid LiqPay callbacks could be rejected and leave paid users on the wrong plan.
- `dependencies/notes`: Stub `ENV.fetch('LIQPAY_PRIVATE_KEY')`, build Base64 JSON payloads, and spy on the service. Keep controller specs at the request level because this is an external API contract.

#### 2. LiqPay webhook service specs

- `priority`: P0
- `domain`: Subscriptions and payment flow
- `recommended_spec_file`: `spec/services/subscriptions/process_liqpay_webhook_service_spec.rb`
- `scenarios`: activates subscription and user plan for `success`; activates for `subscribed`; leaves subscription unchanged and logs for non-success statuses; raises for unknown `order_id`; raises for descriptions that do not identify `starter` or `pro`; clears `cancel_at_period_end` and sets `current_period_end`.
- `risk`: Billing state and feature flags can drift between `subscriptions.plan` and `users.plan`, causing unpaid access or paid access denial.
- `dependencies/notes`: Use subscription factory with `liqpay_order_id`; freeze time for `current_period_end`; assert both `subscription.reload.plan` and `subscription.user.reload.plan`.

#### 3. Subscription upgrade service specs

- `priority`: P0
- `domain`: Subscriptions and payment flow
- `recommended_spec_file`: `spec/services/subscriptions/initiate_upgrade_service_spec.rb`
- `scenarios`: creates a unique `liqpay_order_id`; persists the order id; builds checkout URL containing signed Base64 data; uses correct amount for `starter` and `pro`; rejects invalid plan; rejects same-plan upgrade.
- `risk`: Users can be sent to invalid payment links, charged the wrong amount, or overwrite order tracking incorrectly.
- `dependencies/notes`: Stub `LIQPAY_PUBLIC_KEY`, `LIQPAY_PRIVATE_KEY`, `FRONTEND_URL`, and `API_URL`; decode the `data` query param to verify payload fields instead of matching the full URL string.

#### 4. Account mutation and sensitive response request specs

- `priority`: P0
- `domain`: Accounts and bank sync entry points
- `recommended_spec_file`: `spec/requests/api/v1/accounts_spec.rb`
- `scenarios`: show only current user's account; update allows `name` only; update ignores or rejects `bank_slug` and `access_token`; destroy removes only current user's account and dependent transactions; other-user show/update/destroy return not found; serialized responses never include `access_token`.
- `risk`: Bank credentials can leak or be changed unexpectedly, and users can mutate another tenant's financial data.
- `dependencies/notes`: Extend existing request spec; add explicit JSON attribute checks for sensitive-field exclusion.

#### 5. Bank sync job dispatch specs

- `priority`: P0
- `domain`: Accounts and bank sync entry points
- `recommended_spec_file`: `spec/jobs/bank_sync_job_spec.rb`
- `scenarios`: dispatches Monobank accounts to `BankSync::MonobankService`; dispatches PrivatBank accounts to `BankSync::PrivatbankService`; raises for unsupported `bank_slug`; discards deleted accounts through `discard_on`.
- `risk`: Background sync can call the wrong integration or fail silently for all bank imports.
- `dependencies/notes`: Stub service instances and avoid real Faraday calls; create an unsupported bank case with validation bypass if needed.

#### 6. Transaction category ownership request specs

- `priority`: P0
- `domain`: Transactions and categories
- `recommended_spec_file`: `spec/requests/api/v1/transactions_spec.rb`
- `scenarios`: show returns only current user's transaction; update with another user's `category_id` is rejected or does not persist; update with system/current-user category works; filter by `category_id`, `status`, `uncategorized`, `sort_by`, and `sort_dir`; account filter cannot expose another user's account transactions.
- `risk`: A user can attach private records across tenants or clients can receive incorrect financial transaction views.
- `dependencies/notes`: The current controller permits `category_id` directly, so this spec may reveal an implementation bug. Decide expected behavior before fixing application code in a follow-up.

#### 7. Category CRUD and ownership request specs

- `priority`: P0
- `domain`: Transactions and categories
- `recommended_spec_file`: `spec/requests/api/v1/categories_spec.rb`
- `scenarios`: show system/current-user categories; show other-user category returns not found; create custom category; create validation errors for duplicate names and invalid color; update own category; update system category forbidden; update other-user category not found.
- `risk`: Category APIs can allow tenant leakage, mutation of shared defaults, or invalid UI metadata.
- `dependencies/notes`: Extend existing spec; use `create(:user, :without_callbacks)` where system category seeding would add noisy records.

#### 8. Policy specs for tenant isolation

- `priority`: P0
- `domain`: Authorization policies and tenant isolation
- `recommended_spec_file`: `spec/policies/account_policy_spec.rb`, `spec/policies/category_policy_spec.rb`, `spec/policies/subscription_policy_spec.rb`, `spec/policies/transaction_policy_spec.rb`, `spec/policies/user_policy_spec.rb`
- `scenarios`: owners can access allowed actions; other users cannot; policy scopes return only current tenant records; category scope includes system categories but excludes other users; free subscriptions cannot cancel; users can only view/update themselves.
- `risk`: Pundit rules are central to API security and can regress even if one request path remains covered.
- `dependencies/notes`: Add `pundit-matchers` only later if desired; these specs can be plain RSpec expectations against policy methods and scopes.

### P1

#### 9. Reports request specs

- `priority`: P1
- `domain`: Reports and report generation
- `recommended_spec_file`: `spec/requests/api/v1/reports_spec.rb`
- `scenarios`: Pro user can index own reports with pagination; show own report; cannot show another user's report; free/starter users get 402; create valid report enqueues `ReportGenJob`, returns 202 and `poll_url`; invalid date range returns 422.
- `risk`: Paid report workflows can break, expose another user's generated files, or enqueue invalid work.
- `dependencies/notes`: Use `create(:user, :pro)` and existing report factory; assert job enqueue with report id.

#### 10. Report generation service and job specs

- `priority`: P1
- `domain`: Reports and report generation
- `recommended_spec_file`: `spec/services/report_generator_service_spec.rb`, `spec/jobs/report_gen_job_spec.rb`
- `scenarios`: service collects confirmed transactions in the report period; uses CSV renderer for CSV and PDF renderer for PDF; uploads via `StorageService`; updates report to ready with `file_url`; deletes temp files; job marks report failed and re-raises when service fails; job discards missing report.
- `risk`: Async report generation can leave reports permanently processing or leak temporary files.
- `dependencies/notes`: Stub `Reports::PdfRenderer`, `Reports::CsvRenderer`, and `StorageService.upload`; if renderer classes are not present yet, this spec will expose a missing implementation dependency.

#### 11. Bank sync service specs

- `priority`: P1
- `domain`: Accounts and bank sync entry points
- `recommended_spec_file`: `spec/services/bank_sync/monobank_service_spec.rb`, `spec/services/bank_sync/privatbank_service_spec.rb`, `spec/services/bank_sync/base_bank_service_spec.rb`
- `scenarios`: maps API transactions to signed amounts/directions/status/currency; upserts by `external_id` without duplicates; updates balance and `synced_at`; uses correct date windows; raises/logs Faraday errors.
- `risk`: Duplicate or incorrectly classified transactions corrupt financial reporting and predictions.
- `dependencies/notes`: Stub Faraday clients or use WebMock in a later infrastructure pass; prefer deterministic response doubles if avoiding new gems.

#### 12. Prediction request expansion

- `priority`: P1
- `domain`: Predictions and AI jobs/services
- `recommended_spec_file`: `spec/requests/api/v1/predictions_spec.rb`
- `scenarios`: index returns only current user's predictions with pagination; show returns own prediction; show other-user prediction returns not found; plan gate applies to index/show/generate/latest; response includes `risk_percent`.
- `risk`: Paid feature gates or tenant isolation can regress outside the currently covered latest/generate paths.
- `dependencies/notes`: Extend existing request spec with starter/pro/free users.

#### 13. AI prediction service and job specs

- `priority`: P1
- `domain`: Predictions and AI jobs/services
- `recommended_spec_file`: `spec/services/ai/cash_flow_predictor_service_spec.rb`, `spec/jobs/ai_predict_job_spec.rb`, `spec/jobs/ai_predict_all_job_spec.rb`
- `scenarios`: creates processing prediction; parses valid AI JSON; maps risk score to status; enqueues `AlertJob` only for high risk; raises on invalid JSON; job calls service for existing user; all-job enqueues only starter/pro users.
- `risk`: External AI integration failures can create bad predictions, miss high-risk alerts, or run for unpaid users.
- `dependencies/notes`: Stub `Anthropic::Client`; freeze dates for `predicted_for`; create confirmed transactions/accounts to verify prompt inputs only if prompt contract matters.

#### 14. Model spec expansion

- `priority`: P1
- `domain`: Models and business rules
- `recommended_spec_file`: `spec/models/account_spec.rb`, `spec/models/category_spec.rb`, `spec/models/subscription_spec.rb`, `spec/models/prediction_spec.rb`, `spec/models/report_spec.rb`, `spec/models/user_spec.rb`, `spec/models/transaction_spec.rb`
- `scenarios`: account uniqueness/scopes/synced helper; category uniqueness/color/scopes/deletable/label; subscription features/expired/one-per-user; prediction score thresholds; report period validation/ready helper; user callbacks for default subscription and system categories; transaction aggregate helpers and transfer debit behavior.
- `risk`: Core business rules can drift while request specs still pass on limited paths.
- `dependencies/notes`: Be careful with `User` callbacks and factory traits; use time helpers for expiry and period specs.

#### 15. Background scheduled job specs

- `priority`: P1
- `domain`: Background jobs
- `recommended_spec_file`: `spec/jobs/bank_sync_all_job_spec.rb`, `spec/jobs/cleanup_jwt_denylist_job_spec.rb`
- `scenarios`: bank sync all enqueues only accounts from `Account.needs_sync`; cleanup deletes expired JWT denylist records and leaves future records.
- `risk`: Scheduled maintenance can silently stop syncing stale accounts or allow denylist table growth.
- `dependencies/notes`: Use ActiveJob test helpers and create synced/stale account factories.

### P2

#### 16. Serializer contract specs

- `priority`: P2
- `domain`: Serializers and API response shape
- `recommended_spec_file`: `spec/serializers/api/v1/account_serializer_spec.rb`, `spec/serializers/api/v1/category_serializer_spec.rb`, `spec/serializers/api/v1/prediction_serializer_spec.rb`, `spec/serializers/api/v1/report_serializer_spec.rb`, `spec/serializers/api/v1/subscription_serializer_spec.rb`, `spec/serializers/api/v1/transaction_serializer_spec.rb`, `spec/serializers/api/v1/user_serializer_spec.rb`
- `scenarios`: account omits `access_token`; category exposes `deletable` and `label`; prediction calculates `risk_percent`; report calculates `ready`; subscription exposes `features` and `expired`; transaction exposes `amount_abs` and `categorized`; user omits sensitive authentication fields.
- `risk`: Frontend contracts can break or sensitive fields can appear in API output.
- `dependencies/notes`: Keep these focused; request specs should remain the primary contract tests for full API responses.

#### 17. Auth profile update request specs

- `priority`: P2
- `domain`: Authentication and JWT lifecycle
- `recommended_spec_file`: `spec/requests/api/v1/auth_spec.rb`
- `scenarios`: `PATCH /api/v1/auth/me` updates `full_name` and `phone`; ignores or rejects `email`, `password`, and `plan`; returns 422 for invalid phone/full name.
- `risk`: Profile endpoint can mutate protected identity or billing fields.
- `dependencies/notes`: Extend existing auth request spec.

#### 18. Test helper and infrastructure follow-up

- `priority`: P2
- `domain`: Test infrastructure
- `recommended_spec_file`: `spec/support/active_job.rb`, `spec/support/env_helpers.rb`, `spec/support/external_service_helpers.rb`
- `scenarios`: shared helpers for environment stubbing, LiqPay payload signing, ActiveJob adapter setup, and external service response doubles; later add SimpleCov baseline and coverage thresholds.
- `risk`: Future service/job specs become repetitive and brittle; coverage remains hard to quantify.
- `dependencies/notes`: SimpleCov should be added only in a separate infrastructure task after this audit.

## Infrastructure Notes

- RSpec support already includes FactoryBot, JSON helpers, JWT auth headers, DatabaseCleaner, and Shoulda Matchers.
- Existing request specs use ActiveJob matchers but no dedicated `spec/support/active_job.rb` helper is present; verify adapter setup before broad job spec work.
- No WebMock/VCR dependency is present. Bank and AI service specs should initially use injected doubles/stubs, or introduce HTTP stubbing in a separate test-infrastructure task.
- SimpleCov is intentionally not part of this audit. Add it later if the team wants numeric coverage gates after the behavioral backlog is underway.
