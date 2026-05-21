# FlowSync API — Docker Setup & Test Runner

## Context
You are setting up and verifying the FlowSync API project using Docker.
The project root contains docker-compose.yml which defines these services:
- api      — Ruby on Rails 7.2 API-only app (port 3000)
- sidekiq  — Sidekiq worker (same image as api)
- web      — React frontend (port 5173)
- postgres — PostgreSQL 16 (port 5432)
- redis    — Redis 7 (port 6379)

ALL Rails commands must be run via:
docker compose exec api

NEVER run ruby/rails/bundle commands directly on the host machine.

## Your tasks — execute IN ORDER, stop on any failure and fix it before continuing

### STEP 1 — Verify Docker is available
```
docker --version
docker compose version
```
Both must succeed. If Docker Desktop is not running, start it and wait
until `docker info` returns without error.

### STEP 2 — Verify .env files exist
Check that both files exist:
- flowsync-api/.env.development
- flowsync-api/.env.test

If .env.development is missing:
```
cp flowsync-api/.env.example flowsync-api/.env.development
```

Create flowsync-api/.env.test with this exact content:
```
RAILS_ENV=test
DATABASE_URL=postgresql://flowsync:flowsync_secret@postgres:5432/flowsync_test
REDIS_URL=redis://redis:6379/1
SECRET_KEY_BASE=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa
DEVISE_JWT_SECRET_KEY=bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb
FRONTEND_URL=http://localhost:5173
STORAGE_PROVIDER=local
ANTHROPIC_API_KEY=test_key
LIQPAY_PUBLIC_KEY=test_public
LIQPAY_PRIVATE_KEY=test_private
MAILER_FROM=test@flowsync.app
```

### STEP 3 — Build Docker images
```
docker compose build --no-cache
```
- Watch for any build errors (missing packages, gem compilation failures).
- If a gem fails to compile (e.g. pg needs libpq), add the required
  system package to the Dockerfile.dev RUN apk add line and rebuild.
- Confirm both `api` and `web` images build successfully.

### STEP 4 — Start infrastructure services only
Start postgres and redis first so they are ready before Rails boots:
```
docker compose up -d postgres redis
```
Wait until both are healthy:
```
docker compose ps
```
Repeat until both show status "healthy" or "running".
Verify postgres accepts connections:
```
docker compose exec postgres pg_isready -U flowsync
```
Verify redis responds:
```
docker compose exec redis redis-cli ping
```
Both must return success before proceeding.

### STEP 5 — Initialize ActiveRecord Encryption keys
Start the api container temporarily:
```
docker compose run --rm api bundle exec rails db:encryption:init
```
Copy the output (three key lines). Then add them to Rails credentials:
```
docker compose run --rm -e EDITOR='tee -a' api bundle exec rails credentials:edit
```
Paste the encryption keys when prompted.

Verify credentials are set correctly:
```
docker compose run --rm api bundle exec rails runner \
  'puts Rails.application.credentials.active_record_encryption.inspect'
```
Must print a hash with :primary_key, :deterministic_key, :key_derivation_salt.

### STEP 6 — Setup development database
```
docker compose run --rm api bundle exec rails db:create db:migrate db:seed
```
Expected output includes:
- "Created database 'flowsync_development'"
- No migration errors
- "Seeded N system categories"

If migration fails due to missing UUID extension, the first migration
must enable it. Check db/migrate/001_*.rb contains:
```ruby
def change
  enable_extension 'pgcrypto'
end
```
Create this migration if missing and re-run.

### STEP 7 — Setup test database
```
docker compose run --rm -e RAILS_ENV=test api \
  bundle exec rails db:create db:schema:load
```
Expected:
- "Created database 'flowsync_test'"
- Schema loaded without errors

### STEP 8 — Verify file structure inside the container
Run a single command to check all critical files exist:
```
docker compose run --rm api bash -c '
missing=0
files=(
  "app/controllers/application_controller.rb"
  "app/controllers/api/v1/base_controller.rb"
  "app/controllers/api/v1/auth/sessions_controller.rb"
  "app/controllers/api/v1/auth/registrations_controller.rb"
  "app/controllers/api/v1/auth/me_controller.rb"
  "app/controllers/api/v1/accounts_controller.rb"
  "app/controllers/api/v1/transactions_controller.rb"
  "app/controllers/api/v1/categories_controller.rb"
  "app/controllers/api/v1/predictions_controller.rb"
  "app/controllers/api/v1/reports_controller.rb"
  "app/controllers/api/v1/subscriptions_controller.rb"
  "app/controllers/api/v1/webhooks/liqpay_controller.rb"
  "app/models/user.rb"
  "app/models/account.rb"
  "app/models/transaction.rb"
  "app/models/category.rb"
  "app/models/prediction.rb"
  "app/models/report.rb"
  "app/models/subscription.rb"
  "app/models/jwt_denylist.rb"
  "app/policies/application_policy.rb"
  "app/policies/account_policy.rb"
  "app/policies/transaction_policy.rb"
  "app/policies/category_policy.rb"
  "app/policies/prediction_policy.rb"
  "app/policies/subscription_policy.rb"
  "app/serializers/api/v1/user_serializer.rb"
  "app/serializers/api/v1/account_serializer.rb"
  "app/serializers/api/v1/transaction_serializer.rb"
  "app/serializers/api/v1/category_serializer.rb"
  "app/serializers/api/v1/prediction_serializer.rb"
  "app/serializers/api/v1/report_serializer.rb"
  "app/serializers/api/v1/subscription_serializer.rb"
  "app/services/ai/cash_flow_predictor_service.rb"
  "app/services/bank_sync/base_bank_service.rb"
  "app/services/bank_sync/monobank_service.rb"
  "app/services/bank_sync/privatbank_service.rb"
  "app/services/report_generator_service.rb"
  "app/services/storage_service.rb"
  "app/services/subscriptions/initiate_upgrade_service.rb"
  "app/services/subscriptions/process_liqpay_webhook_service.rb"
  "app/services/subscriptions/cancel_service.rb"
  "app/jobs/bank_sync_job.rb"
  "app/jobs/bank_sync_all_job.rb"
  "app/jobs/ai_predict_job.rb"
  "app/jobs/ai_predict_all_job.rb"
  "app/jobs/report_gen_job.rb"
  "app/jobs/alert_job.rb"
  "app/jobs/cleanup_jwt_denylist_job.rb"
  "spec/rails_helper.rb"
  "spec/support/auth_helpers.rb"
  "spec/support/json_helpers.rb"
  "spec/support/database_cleaner.rb"
  "spec/support/factory_bot.rb"
  "spec/support/shoulda_matchers.rb"
  "spec/factories/users.rb"
  "spec/factories/accounts.rb"
  "spec/factories/categories.rb"
  "spec/factories/transactions.rb"
  "spec/factories/predictions.rb"
  "spec/factories/reports.rb"
  "spec/factories/subscriptions.rb"
  "spec/requests/api/v1/accounts_spec.rb"
  "spec/requests/api/v1/transactions_spec.rb"
  "spec/requests/api/v1/categories_spec.rb"
  "spec/requests/api/v1/predictions_spec.rb"
  "spec/requests/api/v1/subscriptions_spec.rb"
  "spec/models/transaction_spec.rb"
)
for f in "${files[@]}"; do
  [ -f "$f" ] || { echo "MISSING: $f"; missing=$((missing+1)); }
done
echo "---"
echo "Missing files: $missing"
[ $missing -eq 0 ] && echo "ALL FILES PRESENT" || exit 1
'
```
For every MISSING file reported — create it using the project conventions
(see ## Key conventions below). Do not proceed until missing count is 0.

### STEP 9 — Static analysis with RuboCop
```
docker compose run --rm api bundle exec rubocop --parallel --format progress
```
Auto-fix all safe offenses:
```
docker compose run --rm api bundle exec rubocop -A
```
Re-run until exit code is 0 and offense count is 0.
For offenses that cannot be auto-fixed, fix them manually in the host
filesystem (files are mounted as volumes so edits are reflected immediately).

### STEP 10 — Run the full RSpec suite
```
docker compose run --rm \
  -e RAILS_ENV=test \
  api \
  bundle exec rspec \
    --format documentation \
    --format RspecJunitFormatter \
    --out tmp/rspec_results.xml
```

Expected result: 0 failures, 0 errors.

For EVERY failure:
1. Show the full error and backtrace
2. Identify the root cause (missing file, wrong association, bad factory, etc.)
3. Edit the relevant file on the HOST (changes sync via Docker volume)
4. Re-run only the failing spec to confirm fix:
   ```
   docker compose run --rm -e RAILS_ENV=test api \
     bundle exec rspec spec/path/to/failing_spec.rb --format documentation
   ```
5. After all individual fixes, re-run the full suite.

Do NOT mark this step complete until the full suite exits with code 0.

### STEP 11 — Boot and health check
Start the full stack:
```
docker compose up -d
```
Wait 15 seconds for Rails to boot, then check health endpoint:
```
sleep 15
curl -s -o /dev/null -w "%{http_code}" http://localhost:3000/up
```
Must return 200.

Also verify Sidekiq is running:
```
docker compose exec redis redis-cli -n 0 info keyspace
```
Must show Sidekiq queues registered.

Check logs for any boot errors:
```
docker compose logs api --tail=50
docker compose logs sidekiq --tail=20
```
No ERROR or FATAL lines allowed.

Tear down after verification:
```
docker compose down
```

### STEP 12 — Final report
Output a structured summary:
```
=== FlowSync API — Docker Setup Report ===

[ ] Step 1  — Docker version:     Docker X.X / Compose X.X
[ ] Step 2  — Env files:          .env.development + .env.test present
[ ] Step 3  — Docker build:       api image OK / web image OK
[ ] Step 4  — Infrastructure:     postgres healthy / redis healthy
[ ] Step 5  — Encryption keys:    credentials updated
[ ] Step 6  — Dev database:       migrations OK / seed OK
[ ] Step 7  — Test database:      schema loaded OK
[ ] Step 8  — File structure:     N/N files present
[ ] Step 9  — RuboCop:            0 offenses
[ ] Step 10 — RSpec:              N examples, 0 failures, N pending
[ ] Step 11 — Boot check:         GET /up → 200 OK / Sidekiq OK

Issues encountered and fixed:
1. ...
2. ...

Ready for frontend integration: YES / NO
```

## Key conventions — use when creating any missing file

1. All files start with `# frozen_string_literal: true`
2. Single quotes for strings (not double quotes)
3. Comments in English only
4. UUID primary keys: `id: :uuid` in every migration
5. All controllers inherit from `Api::V1::BaseController`
   except webhooks (inherit from `ApplicationController`)
6. Every controller action must call `authorize` or `policy_scope` —
   omitting this will cause Pundit::AuthorizationNotPerformedError
7. Serializers use `jsonapi-serializer` gem (JSONAPI::Serializer)
8. Jobs inherit from `ApplicationJob`, always define `retry_on` and `discard_on`
9. Services are POROs with a single public `#call` method
10. JSON error format: `{ errors: [{ status:, title:, detail: }] }`
11. Never put business logic in controllers — use Service Objects

## Stub templates for missing jobs

BankSyncAllJob:
```ruby
# frozen_string_literal: true

class BankSyncAllJob < ApplicationJob
  queue_as :default

  def perform
    Account.needs_sync.find_each { |account| BankSyncJob.perform_later(account.id) }
  end
end
```

AiPredictAllJob:
```ruby
# frozen_string_literal: true

class AiPredictAllJob < ApplicationJob
  queue_as :low

  def perform
    User.joins(:subscription).where(subscriptions: { plan: [1, 2] }).find_each do |user|
      AiPredictJob.perform_later(user.id)
    end
  end
end
```

AlertJob:
```ruby
# frozen_string_literal: true

class AlertJob < ApplicationJob
  queue_as :critical

  discard_on ActiveRecord::RecordNotFound

  def perform(user_id, prediction_id)
    user       = User.find(user_id)
    prediction = Prediction.find(prediction_id)
    return unless prediction.high_risk?

    Rails.logger.info "High risk alert for user #{user.email}: score #{prediction.risk_score}"
  end
end
```

CleanupJwtDenylistJob:
```ruby
# frozen_string_literal: true

class CleanupJwtDenylistJob < ApplicationJob
  queue_as :low

  def perform
    deleted = JwtDenylist.where('exp < ?', Time.current).delete_all
    Rails.logger.info "Cleaned up #{deleted} expired JWT tokens"
  end
end
```

BaseBankService:
```ruby
# frozen_string_literal: true

module BankSync
  class BaseBankService
    def initialize(account)
      @account = account
    end

    def call
      raise NotImplementedError, "#{self.class} must implement #call"
    end

    private

    def update_balance(new_balance)
      @account.update!(balance: new_balance, synced_at: Time.current)
    end

    def upsert_transaction(attrs)
      Transaction.find_or_initialize_by(
        account_id:  @account.id,
        external_id: attrs[:external_id]
      ).tap { |t| t.update!(attrs) }
    end
  end
end
```

MonobankService (stub — real implementation needs API token):
```ruby
# frozen_string_literal: true

module BankSync
  class MonobankService < BaseBankService
    API_URL = 'https://api.monobank.ua'.freeze

    def call
      response = fetch_statement
      process_transactions(response)
      update_balance(fetch_balance)
    rescue Faraday::Error => e
      Rails.logger.error "Monobank sync failed for account #{@account.id}: #{e.message}"
      raise
    end

    private

    def fetch_statement
      client.get("/personal/statement/0/#{30.days.ago.to_i}/#{Time.current.to_i}").body
    end

    def fetch_balance
      client.get('/personal/client-info').body.dig('accounts', 0, 'balance').to_f / 100
    end

    def process_transactions(data)
      Array(data).each do |item|
        upsert_transaction(
          external_id: item['id'],
          amount:      item['amount'].to_f / 100,
          direction:   item['amount'].negative? ? :expense : :income,
          description: item['description'],
          occurred_on: Time.at(item['time']).to_date,
          currency:    :UAH,
          status:      :confirmed
        )
      end
    end

    def client
      @client ||= Faraday.new(url: API_URL) do |f|
        f.headers['X-Token'] = @account.access_token
        f.headers['Content-Type'] = 'application/json'
        f.response :json
        f.request :retry, max: 2
      end
    end
  end
end
```