# Admin Panel And AI Clients Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add a secure admin API and React admin panel for user management, system category template sync, and globally active AI client configuration for predictions.

**Architecture:** Backend changes are split into auth foundation, admin namespace, category slug/sync, and AI client provider adapters. Frontend changes add an `/admin/*` route tree inside the existing app with dedicated RTK Query modules and pages. Backend authorization and provider validation remain authoritative; frontend guards only improve navigation and UX.

**Tech Stack:** Rails 7.2, Ruby 3.3, Devise JWT, Pundit, JSONAPI::Serializer, Active Record encryption, Faraday, RSpec, React, TypeScript, Vite, React Router, Redux Toolkit Query, Vitest.

---

## File Structure

Backend files to create:

- `flowsync-api/db/migrate/008_add_admin_fields_to_users.rb`: adds `users.role` and `users.blocked_at`.
- `flowsync-api/db/migrate/009_add_slug_to_categories.rb`: adds/backfills `categories.slug` and slug indexes.
- `flowsync-api/db/migrate/010_create_ai_clients.rb`: creates AI client configuration table, unique active index, and check constraint.
- `flowsync-api/app/models/ai_client.rb`: encrypted API key, provider enum, activation rules, masking, URL validation.
- `flowsync-api/app/controllers/api/v1/admin/base_controller.rb`: admin authentication/authorization foundation.
- `flowsync-api/app/controllers/api/v1/admin/users_controller.rb`: admin user list/show/update/block/unblock.
- `flowsync-api/app/controllers/api/v1/admin/categories_controller.rb`: system category template CRUD and sync.
- `flowsync-api/app/controllers/api/v1/admin/ai_clients_controller.rb`: AI client CRUD, activate, and test endpoint.
- `flowsync-api/app/policies/admin/application_policy.rb`: admin policy base.
- `flowsync-api/app/policies/admin/user_policy.rb`: user admin authorization and scope.
- `flowsync-api/app/policies/admin/category_policy.rb`: category template admin authorization and scope.
- `flowsync-api/app/policies/admin/ai_client_policy.rb`: AI client admin authorization and scope.
- `flowsync-api/app/serializers/api/v1/admin/user_serializer.rb`: admin user response attributes.
- `flowsync-api/app/serializers/api/v1/admin/category_serializer.rb`: admin category response attributes.
- `flowsync-api/app/serializers/api/v1/admin/ai_client_serializer.rb`: admin AI client response attributes without raw keys.
- `flowsync-api/app/services/admin/update_user_service.rb`: transactional profile/role/plan update with subscription synchronization.
- `flowsync-api/app/services/admin/sync_system_categories_service.rb`: slug-based propagation to user system copies.
- `flowsync-api/app/services/ai/client_url_validator.rb`: save-time and request-time base URL validation.
- `flowsync-api/app/services/ai/provider_response.rb`: small value object for adapter response text.
- `flowsync-api/app/services/ai/provider_dispatcher.rb`: loads active client and calls the selected adapter.
- `flowsync-api/app/services/ai/adapters/anthropic_adapter.rb`: Faraday Anthropic messages adapter.
- `flowsync-api/app/services/ai/adapters/openai_adapter.rb`: Faraday OpenAI chat completions adapter using class `Ai::Adapters::OpenaiAdapter`.
- `flowsync-api/app/services/ai/adapters/openai_compatible_adapter.rb`: Faraday OpenAI-compatible adapter using class `Ai::Adapters::OpenaiCompatibleAdapter`.
- `flowsync-api/app/services/ai/errors.rb`: typed provider errors.
- `flowsync-api/lib/tasks/admin.rake`: `admin:promote[email]` and `admin:promote[email,true]`.
- `flowsync-api/spec/factories/ai_clients.rb`: AI client factory.
- `flowsync-api/spec/requests/api/v1/admin/users_spec.rb`: admin user endpoint specs.
- `flowsync-api/spec/requests/api/v1/admin/categories_spec.rb`: admin category endpoint specs.
- `flowsync-api/spec/requests/api/v1/admin/ai_clients_spec.rb`: admin AI client endpoint specs.
- `flowsync-api/spec/models/ai_client_spec.rb`: validation, encryption, mask, activation specs.
- `flowsync-api/spec/services/admin/update_user_service_spec.rb`: plan/subscription and last-admin safety specs.
- `flowsync-api/spec/services/admin/sync_system_categories_service_spec.rb`: slug sync specs.
- `flowsync-api/spec/services/ai/provider_dispatcher_spec.rb`: adapter routing and missing active client specs.
- `flowsync-api/spec/services/ai/adapters/anthropic_adapter_spec.rb`: Anthropic request/response/error specs.
- `flowsync-api/spec/services/ai/adapters/openai_adapter_spec.rb`: OpenAI request/response/error specs.
- `flowsync-api/spec/services/ai/adapters/openai_compatible_adapter_spec.rb`: compatible endpoint URL validation specs.

Backend files to modify:

- `flowsync-api/config/routes.rb`: add `/api/v1/admin/*` routes.
- `flowsync-api/app/models/user.rb`: role enum, blocked helpers, Devise blocked-login hooks, category copy update.
- `flowsync-api/app/models/category.rb`: slug validation, template/user uniqueness, deletable semantics.
- `flowsync-api/app/controllers/api/v1/base_controller.rb`: reject blocked authenticated users.
- `flowsync-api/app/serializers/api/v1/user_serializer.rb`: expose `role` and `blocked_at`.
- `flowsync-api/app/serializers/api/v1/category_serializer.rb`: expose `slug`.
- `flowsync-api/app/services/ai/cash_flow_predictor_service.rb`: use provider dispatcher and create prediction only after successful parse.
- `flowsync-api/app/jobs/ai_predict_job.rb`: skip blocked users and retry only retryable AI errors.
- `flowsync-api/app/jobs/ai_predict_all_job.rb`: enqueue only unblocked eligible users.
- `flowsync-api/spec/requests/api/v1/auth_spec.rb`: blocked login and blocked token specs.
- `flowsync-api/spec/models/user_spec.rb`: role/blocking specs.
- `flowsync-api/spec/models/category_spec.rb`: slug specs.
- `flowsync-api/spec/jobs/ai_predict_job_spec.rb`: blocked and typed error retry behavior.
- `flowsync-api/spec/jobs/ai_predict_all_job_spec.rb`: unblocked eligible selection.
- `flowsync-api/spec/services/ai/cash_flow_predictor_service_spec.rb`: missing active client, invalid JSON, no processing residue.
- `flowsync-api/Gemfile`: remove unused `anthropic` gem only after Faraday adapters replace it, if no other code uses it.

Frontend files to create:

- `flowsync-web/src/layouts/AdminLayout.tsx`: compact admin shell.
- `flowsync-web/src/shared/components/AdminProtectedRoute.tsx`: authenticated admin route guard.
- `flowsync-web/src/features/admin/adminUsersApi.ts`: RTK Query admin users API.
- `flowsync-web/src/features/admin/adminCategoriesApi.ts`: RTK Query admin categories API.
- `flowsync-web/src/features/admin/adminAiClientsApi.ts`: RTK Query admin AI clients API.
- `flowsync-web/src/features/admin/AdminUsersPage.tsx`: users table, filters, edit panel, block/unblock.
- `flowsync-web/src/features/admin/AdminCategoriesPage.tsx`: system category CRUD and explicit sync.
- `flowsync-web/src/features/admin/AdminAiClientsPage.tsx`: AI client CRUD, activate, test, delete.
- `flowsync-web/src/features/admin/AdminUsersPage.test.tsx`: filters and block/unblock confirmation.
- `flowsync-web/src/features/admin/AdminCategoriesPage.test.tsx`: form and sync confirmation.
- `flowsync-web/src/features/admin/AdminAiClientsPage.test.tsx`: provider validation, mask, activate/test/delete.
- `flowsync-web/src/shared/components/AdminProtectedRoute.test.tsx`: guard behavior.

Frontend files to modify:

- `flowsync-web/src/router.tsx`: add `/admin`, `/admin/users`, `/admin/categories`, `/admin/ai-clients`.
- `flowsync-web/src/layouts/Sidebar.tsx`: show Admin entry only for admin users.
- `flowsync-web/src/store/baseApi.ts`: add `AdminUser`, `AdminCategory`, `AiClient` cache tags.
- `flowsync-web/src/shared/types/models.types.ts`: add role/block fields, category slug, `AiClient`.
- `flowsync-web/src/shared/types/api.types.ts`: add admin JSONAPI collection/request types if absent.

---

### Task 1: Backend Auth Foundation

**Files:**
- Create: `flowsync-api/db/migrate/008_add_admin_fields_to_users.rb`
- Modify: `flowsync-api/app/models/user.rb`
- Modify: `flowsync-api/app/controllers/api/v1/base_controller.rb`
- Modify: `flowsync-api/app/serializers/api/v1/user_serializer.rb`
- Modify: `flowsync-api/spec/factories/users.rb`
- Test: `flowsync-api/spec/models/user_spec.rb`
- Test: `flowsync-api/spec/requests/api/v1/auth_spec.rb`

- [ ] **Step 1: Write failing model specs for role and blocking**

Add examples to `flowsync-api/spec/models/user_spec.rb`:

```ruby
describe 'admin role and blocking' do
  it { is_expected.to define_enum_for(:role).with_values(user: 0, admin: 1).backed_by_column_of_type(:integer) }

  it 'defaults to user role' do
    expect(create(:user)).to be_user
  end

  it 'reports blocked state from blocked_at' do
    user = build(:user, blocked_at: Time.current)
    expect(user).to be_blocked
  end

  it 'keeps Devise authentication active for unblocked users' do
    expect(build(:user)).to be_active_for_authentication
  end

  it 'makes blocked users inactive for Devise login' do
    expect(build(:user, blocked_at: Time.current)).not_to be_active_for_authentication
  end
end
```

- [ ] **Step 2: Write failing request specs for blocked login and existing token**

Add to `flowsync-api/spec/requests/api/v1/auth_spec.rb`:

```ruby
it 'does not issue a JWT when a blocked user logs in' do
  user.update!(blocked_at: Time.current)

  post '/api/v1/auth/login',
       params:  { user: { email: user.email, password: 'Password1!' } },
       headers: json_headers

  expect(response).to have_http_status(:unauthorized)
  expect(json_body.dig(:meta, :token)).to be_nil
end
```

Add a separate authenticated request example:

```ruby
it 'returns 403 when an already-authenticated user becomes blocked' do
  token_headers = auth_headers(user)
  user.update!(blocked_at: Time.current)

  get '/api/v1/auth/me', headers: json_headers.merge(token_headers)

  expect(response).to have_http_status(:forbidden)
  expect(json_errors.first[:detail]).to include('blocked')
end
```

- [ ] **Step 3: Run the focused failing specs**

Run: `cd flowsync-api && make test-command RSPEC_ARGS="spec/models/user_spec.rb spec/requests/api/v1/auth_spec.rb"`

Expected: failures mention missing `role`, missing `blocked_at`, and missing blocked request handling.

- [ ] **Step 4: Add the user migration**

Create `flowsync-api/db/migrate/008_add_admin_fields_to_users.rb`:

```ruby
# frozen_string_literal: true

class AddAdminFieldsToUsers < ActiveRecord::Migration[7.2]
  def change
    add_column :users, :role, :integer, null: false, default: 0
    add_column :users, :blocked_at, :datetime

    add_index :users, :role
    add_index :users, :blocked_at
  end
end
```

- [ ] **Step 5: Add role and blocking behavior to `User`**

Update `flowsync-api/app/models/user.rb`:

```ruby
enum :plan, { free: 0, starter: 1, pro: 2 }, default: :free
enum :role, { user: 0, admin: 1 }, default: :user

def blocked?
  blocked_at.present?
end

def active_for_authentication?
  super && !blocked?
end

def inactive_message
  blocked? ? :invalid : super
end
```

- [ ] **Step 6: Reject blocked users after JWT authentication**

Update `flowsync-api/app/controllers/api/v1/base_controller.rb`:

```ruby
before_action :authenticate_user!
before_action :reject_blocked_user!
```

Add the private method:

```ruby
def reject_blocked_user!
  return unless current_user&.blocked?

  render_error('forbidden', 'Your account is blocked', :forbidden)
end
```

- [ ] **Step 7: Expose admin-related user attributes**

Update `flowsync-api/app/serializers/api/v1/user_serializer.rb` attributes:

```ruby
attributes :full_name,
           :email,
           :phone,
           :plan,
           :role,
           :blocked_at,
           :confirmed_at,
           :created_at
```

- [ ] **Step 8: Update the user factory**

In `flowsync-api/spec/factories/users.rb`, add default admin fields:

```ruby
role { :user }
blocked_at { nil }

trait :admin do
  role { :admin }
end

trait :blocked do
  blocked_at { Time.current }
end
```

- [ ] **Step 9: Migrate test database and run focused specs**

Run: `cd flowsync-api && docker compose run --rm api bin/rails db:migrate RAILS_ENV=test`

Run: `cd flowsync-api && make test-command RSPEC_ARGS="spec/models/user_spec.rb spec/requests/api/v1/auth_spec.rb"`

Expected: PASS.

- [ ] **Step 10: Commit**

```bash
git add flowsync-api/db/migrate/008_add_admin_fields_to_users.rb flowsync-api/app/models/user.rb flowsync-api/app/controllers/api/v1/base_controller.rb flowsync-api/app/serializers/api/v1/user_serializer.rb flowsync-api/spec/factories/users.rb flowsync-api/spec/models/user_spec.rb flowsync-api/spec/requests/api/v1/auth_spec.rb flowsync-api/db/schema.rb
git commit -m "Add admin role and blocking foundation"
```

### Task 2: Admin Namespace And User Management API

**Files:**
- Modify: `flowsync-api/config/routes.rb`
- Create: `flowsync-api/app/controllers/api/v1/admin/base_controller.rb`
- Create: `flowsync-api/app/controllers/api/v1/admin/users_controller.rb`
- Create: `flowsync-api/app/policies/admin/application_policy.rb`
- Create: `flowsync-api/app/policies/admin/user_policy.rb`
- Create: `flowsync-api/app/serializers/api/v1/admin/user_serializer.rb`
- Create: `flowsync-api/app/services/admin/update_user_service.rb`
- Create: `flowsync-api/lib/tasks/admin.rake`
- Test: `flowsync-api/spec/requests/api/v1/admin/users_spec.rb`
- Test: `flowsync-api/spec/services/admin/update_user_service_spec.rb`

- [ ] **Step 1: Write request specs for admin user endpoints**

Create `flowsync-api/spec/requests/api/v1/admin/users_spec.rb` with examples covering unauthenticated `401`, regular user `403`, blocked admin `403`, admin index filters, show, update, block, and unblock:

```ruby
# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Api::V1::Admin::Users', type: :request do
  let(:admin) { create(:user, :admin) }
  let(:regular_user) { create(:user) }

  describe 'GET /api/v1/admin/users' do
    it 'requires authentication' do
      get '/api/v1/admin/users'
      expect(response).to have_http_status(:unauthorized)
    end

    it 'forbids non-admin users' do
      get '/api/v1/admin/users', headers: auth_headers(regular_user)
      expect(response).to have_http_status(:forbidden)
    end

    it 'returns filtered users with pagination metadata' do
      create(:user, full_name: 'Alice Admin', role: :admin, plan: :pro)
      create(:user, full_name: 'Bob User', role: :user, plan: :free)

      get '/api/v1/admin/users',
          params:  { q: 'alice', role: 'admin', plan: 'pro', page: 1, per_page: 10 },
          headers: auth_headers(admin)

      expect(response).to have_http_status(:ok)
      expect(json_data[:data].length).to eq(1)
      expect(json_data[:data].first[:attributes]).to include(full_name: 'Alice Admin', role: 'admin', plan: 'pro')
      expect(json_meta).to include(:total, :page, :per_page, :total_pages)
    end
  end

  describe 'PATCH /api/v1/admin/users/:id' do
    it 'updates profile, role, and subscription-backed plan in one transaction' do
      user = create(:user, plan: :free)

      patch "/api/v1/admin/users/#{user.id}",
            params:  { user: { full_name: 'New Name', email: 'new@example.test', phone: '+380991234567', role: 'admin', plan: 'pro' } },
            headers: auth_headers(admin)

      expect(response).to have_http_status(:ok)
      expect(user.reload).to have_attributes(full_name: 'New Name', email: 'new@example.test', role: 'admin', plan: 'pro')
      expect(user.subscription.reload.plan).to eq('pro')
    end

    it 'makes prediction and report access observe the updated subscription plan immediately' do
      user = create(:user, plan: :free)
      expect(user.subscription).to be_free

      post '/api/v1/predictions/generate', headers: auth_headers(user)
      expect(response).to have_http_status(:payment_required)

      post '/api/v1/reports',
           params:  { report: { report_type: 'cash_flow', format: 'pdf', period_start: 30.days.ago.to_date, period_end: Date.current } },
           headers: auth_headers(user)
      expect(response).to have_http_status(:payment_required)

      patch "/api/v1/admin/users/#{user.id}",
            params:  { user: { plan: 'pro' } },
            headers: auth_headers(admin)

      expect(response).to have_http_status(:ok)
      expect(user.reload.plan).to eq('pro')
      expect(user.subscription.reload.plan).to eq('pro')

      post '/api/v1/predictions/generate', headers: auth_headers(user)
      expect(response).to have_http_status(:accepted)

      post '/api/v1/reports',
           params:  { report: { report_type: 'cash_flow', format: 'pdf', period_start: 30.days.ago.to_date, period_end: Date.current } },
           headers: auth_headers(user)
      expect(response).to have_http_status(:accepted)
    end
  end
end
```

- [ ] **Step 2: Write service specs for last-active-admin protection**

Create `flowsync-api/spec/services/admin/update_user_service_spec.rb`:

```ruby
# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Admin::UpdateUserService do
  it 'rejects demoting the last active admin' do
    admin = create(:user, :admin)

    result = described_class.new(admin, { role: 'user' }).call

    expect(result).not_to be_success
    expect(result.errors[:role]).to include('cannot demote the last active admin')
    expect(admin.reload).to be_admin
  end

  it 'creates a missing subscription before applying a plan' do
    admin = create(:user, :admin)
    user = create(:user)
    user.subscription.destroy!

    result = described_class.new(user, { plan: 'starter' }).call

    expect(result).to be_success
    expect(user.reload.plan).to eq('starter')
    expect(user.subscription).to be_active
    expect(user.subscription.plan).to eq('starter')
  end
end
```

- [ ] **Step 3: Run the failing admin user specs**

Run: `cd flowsync-api && make test-command RSPEC_ARGS="spec/requests/api/v1/admin/users_spec.rb spec/services/admin/update_user_service_spec.rb"`

Expected: route/class missing failures.

- [ ] **Step 4: Add admin routes**

Inside `namespace :api do namespace :v1 do`, add:

```ruby
namespace :admin do
  resources :users, only: %i[index show update] do
    member do
      post :block
      post :unblock
    end
  end
end
```

- [ ] **Step 5: Add admin base controller and policy base**

Create `flowsync-api/app/controllers/api/v1/admin/base_controller.rb`:

```ruby
# frozen_string_literal: true

module Api
  module V1
    module Admin
      class BaseController < Api::V1::BaseController
        before_action :require_admin!

        private

        def require_admin!
          return if current_user&.admin?

          render_error('forbidden', 'Admin access is required', :forbidden)
        end
      end
    end
  end
end
```

Create `flowsync-api/app/policies/admin/application_policy.rb`:

```ruby
# frozen_string_literal: true

module Admin
  class ApplicationPolicy < ApplicationPolicy
    def initialize(user, record)
      super
      raise Pundit::NotAuthorizedError unless user&.admin?
    end

    class Scope < ApplicationPolicy::Scope
      def resolve
        raise Pundit::NotAuthorizedError unless user&.admin?

        scope.all
      end
    end
  end
end
```

- [ ] **Step 6: Add admin user policy and serializer**

Create `flowsync-api/app/policies/admin/user_policy.rb`:

```ruby
# frozen_string_literal: true

module Admin
  class UserPolicy < ApplicationPolicy
    def index? = user.admin?
    def show? = user.admin?
    def update? = user.admin?
    def block? = user.admin?
    def unblock? = user.admin?

    class Scope < ApplicationPolicy::Scope
      def resolve
        raise Pundit::NotAuthorizedError unless user&.admin?

        scope.all
      end
    end
  end
end
```

Create `flowsync-api/app/serializers/api/v1/admin/user_serializer.rb`:

```ruby
# frozen_string_literal: true

module Api
  module V1
    module Admin
      class UserSerializer
        include JSONAPI::Serializer

        set_type :user
        attributes :full_name, :email, :phone, :plan, :role, :blocked_at, :created_at, :updated_at

        attribute(:confirmed) { |user| user.confirmed_at.present? }
      end
    end
  end
end
```

- [ ] **Step 7: Implement transactional user update service**

Create `flowsync-api/app/services/admin/update_user_service.rb`:

```ruby
# frozen_string_literal: true

module Admin
  class UpdateUserService
    Result = Struct.new(:success?, :user, :errors, keyword_init: true)

    def initialize(user, attributes)
      @user = user
      @attributes = attributes.to_h.symbolize_keys
    end

    def call
      return failure(role: ['cannot demote the last active admin']) if demoting_last_active_admin?

      User.transaction do
        @user.assign_attributes(profile_attributes)
        sync_subscription_plan! if @attributes.key?(:plan)
        @user.save!
      end

      Result.new(success?: true, user: @user, errors: {})
    rescue ActiveRecord::RecordInvalid => e
      failure(e.record.errors.messages)
    end

    private

    def profile_attributes
      @attributes.slice(:full_name, :email, :phone, :plan, :role)
    end

    def sync_subscription_plan!
      subscription = @user.subscription || @user.build_subscription(status: :active)
      subscription.plan = @attributes[:plan]
      subscription.status = :active if subscription.new_record?
      subscription.save!
    end

    def demoting_last_active_admin?
      @user.admin? &&
        @attributes[:role] == 'user' &&
        User.admin.where(blocked_at: nil).where.not(id: @user.id).none?
    end

    def failure(errors)
      Result.new(success?: false, user: @user, errors:)
    end
  end
end
```

- [ ] **Step 8: Implement admin users controller**

Create `flowsync-api/app/controllers/api/v1/admin/users_controller.rb` with index filters `q`, `role`, `plan`, and `blocked`; `block` must reject blocking the last active admin:

```ruby
# frozen_string_literal: true

module Api
  module V1
    module Admin
      class UsersController < BaseController
        before_action :set_user, only: %i[show update block unblock]

        def index
          users = policy_scope([:admin, User]).order(created_at: :desc)
          users = users.where('email ILIKE :q OR full_name ILIKE :q', q: "%#{params[:q]}%") if params[:q].present?
          users = users.where(role: params[:role]) if params[:role].present?
          users = users.where(plan: params[:plan]) if params[:plan].present?
          users = params[:blocked] == 'true' ? users.where.not(blocked_at: nil) : users.where(blocked_at: nil) if params[:blocked].present?

          paginated = paginate(users)
          render json: Api::V1::Admin::UserSerializer.new(paginated).serializable_hash.merge(meta: pagination_meta(paginated))
        end

        def show
          authorize [:admin, @user]
          render json: Api::V1::Admin::UserSerializer.new(@user).serializable_hash
        end

        def update
          authorize [:admin, @user]
          result = ::Admin::UpdateUserService.new(@user, user_params).call

          if result.success?
            render json: Api::V1::Admin::UserSerializer.new(result.user).serializable_hash
          else
            render_unprocessable(result.errors)
          end
        end

        def block
          authorize [:admin, @user]
          if @user.admin? && User.admin.where(blocked_at: nil).where.not(id: @user.id).none?
            render_unprocessable(role: ['cannot block the last active admin'])
            return
          end

          @user.update!(blocked_at: Time.current)
          render json: Api::V1::Admin::UserSerializer.new(@user).serializable_hash
        end

        def unblock
          authorize [:admin, @user]
          @user.update!(blocked_at: nil)
          render json: Api::V1::Admin::UserSerializer.new(@user).serializable_hash
        end

        private

        def set_user
          @user = User.find(params[:id])
        end

        def user_params
          params.require(:user).permit(:full_name, :email, :phone, :plan, :role)
        end
      end
    end
  end
end
```

- [ ] **Step 9: Add admin promotion rake task**

Create `flowsync-api/lib/tasks/admin.rake`:

```ruby
# frozen_string_literal: true

namespace :admin do
  desc 'Promote an existing user to admin. Usage: bin/rails "admin:promote[email@example.com,true]" to also unblock.'
  task :promote, %i[email unblock] => :environment do |_task, args|
    email = args[:email].to_s.strip
    abort 'email is required' if email.blank?

    user = User.find_by(email:)
    abort "user not found: #{email}" unless user

    user.role = :admin
    user.blocked_at = nil if ActiveModel::Type::Boolean.new.cast(args[:unblock])
    user.save!

    puts "Promoted #{user.email} to admin"
  end
end
```

- [ ] **Step 10: Run focused specs and lint changed Ruby**

Run: `cd flowsync-api && make test-command RSPEC_ARGS="spec/requests/api/v1/admin/users_spec.rb spec/services/admin/update_user_service_spec.rb"`

Run: `cd flowsync-api && make lint`

Expected: PASS.

- [ ] **Step 11: Commit**

```bash
git add flowsync-api/config/routes.rb flowsync-api/app/controllers/api/v1/admin flowsync-api/app/policies/admin flowsync-api/app/serializers/api/v1/admin flowsync-api/app/services/admin/update_user_service.rb flowsync-api/lib/tasks/admin.rake flowsync-api/spec/requests/api/v1/admin/users_spec.rb flowsync-api/spec/services/admin/update_user_service_spec.rb
git commit -m "Add admin user management API"
```

### Task 3: Category Slugs And Admin Category Sync

**Files:**
- Create: `flowsync-api/db/migrate/009_add_slug_to_categories.rb`
- Modify: `flowsync-api/app/models/category.rb`
- Modify: `flowsync-api/app/models/user.rb`
- Modify: `flowsync-api/app/serializers/api/v1/category_serializer.rb`
- Modify: `flowsync-api/config/routes.rb`
- Create: `flowsync-api/app/controllers/api/v1/admin/categories_controller.rb`
- Create: `flowsync-api/app/policies/admin/category_policy.rb`
- Create: `flowsync-api/app/serializers/api/v1/admin/category_serializer.rb`
- Create: `flowsync-api/app/services/admin/sync_system_categories_service.rb`
- Test: `flowsync-api/spec/models/category_spec.rb`
- Test: `flowsync-api/spec/services/admin/sync_system_categories_service_spec.rb`
- Test: `flowsync-api/spec/requests/api/v1/admin/categories_spec.rb`

- [ ] **Step 1: Write failing specs for slug validations and sync**

Add to `flowsync-api/spec/models/category_spec.rb`:

```ruby
describe 'slug' do
  it { is_expected.to validate_presence_of(:slug) }

  it 'requires unique template slugs' do
    create(:category, user: nil, is_system: true, slug: 'salary')
    duplicate = build(:category, user: nil, is_system: true, slug: 'salary')

    expect(duplicate).not_to be_valid
    expect(duplicate.errors[:slug]).to include('already exists')
  end

  it 'allows different users to share the same slug' do
    first = create(:user)
    second = create(:user)

    create(:category, user: first, is_system: true, slug: 'salary')
    category = build(:category, user: second, is_system: true, slug: 'salary')

    expect(category).to be_valid
  end
end
```

Create `flowsync-api/spec/services/admin/sync_system_categories_service_spec.rb`:

```ruby
# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Admin::SyncSystemCategoriesService do
  it 'updates user system copies by slug and does not touch custom categories' do
    template = create(:category, user: nil, is_system: true, name: 'Revenue', slug: 'revenue', icon: 'wallet', color: '#00AA00', kind: :income)
    user = create(:user)
    copy = create(:category, user:, is_system: true, name: 'Old Revenue', slug: 'revenue', kind: :expense)
    custom = create(:category, user:, is_system: false, name: 'Custom Revenue', slug: 'custom-revenue')

    result = described_class.new.call

    expect(result.updated).to eq(1)
    expect(copy.reload).to have_attributes(name: template.name, icon: template.icon, color: template.color, kind: template.kind, slug: template.slug)
    expect(custom.reload.name).to eq('Custom Revenue')
  end
end
```

- [ ] **Step 2: Write failing admin category request specs**

Create `flowsync-api/spec/requests/api/v1/admin/categories_spec.rb` covering admin-only access, index ordering, create/update/destroy, destroy rejection when user copies exist, and sync response:

```ruby
it 'rejects deleting a template that has synced user copies' do
  template = create(:category, user: nil, is_system: true, slug: 'salary')
  user = create(:user)
  create(:category, user:, is_system: true, slug: 'salary')

  delete "/api/v1/admin/categories/#{template.id}", headers: auth_headers(admin)

  expect(response).to have_http_status(:unprocessable_content)
  expect(Category.exists?(template.id)).to be(true)
end
```

- [ ] **Step 3: Run the failing category specs**

Run: `cd flowsync-api && make test-command RSPEC_ARGS="spec/models/category_spec.rb spec/services/admin/sync_system_categories_service_spec.rb spec/requests/api/v1/admin/categories_spec.rb"`

Expected: slug column and admin category classes are missing.

- [ ] **Step 4: Add category slug migration**

Create `flowsync-api/db/migrate/009_add_slug_to_categories.rb`:

```ruby
# frozen_string_literal: true

class AddSlugToCategories < ActiveRecord::Migration[7.2]
  class MigrationCategory < ActiveRecord::Base
    self.table_name = 'categories'
  end

  def up
    add_column :categories, :slug, :string

    templates_by_name = MigrationCategory.where(user_id: nil, is_system: true).group_by(&:name)
    MigrationCategory.where(user_id: nil, is_system: true).order(:created_at, :id).each_with_index do |category, index|
      category.update_columns(slug: unique_slug(category.name, category.id, index))
    end

    MigrationCategory.where.not(user_id: nil).where(is_system: true).find_each do |copy|
      template = templates_by_name[copy.name]&.one? ? templates_by_name[copy.name].first : nil
      next copy.update_columns(slug: unique_slug(copy.name, copy.id, 0)) unless template

      copy.update_columns(slug: template.slug, kind: template.kind)
    end

    MigrationCategory.where(slug: nil).find_each do |category|
      category.update_columns(slug: unique_slug(category.name, category.id, 0))
    end

    change_column_null :categories, :slug, false

    add_index :categories, :slug, unique: true, where: 'user_id IS NULL', name: 'index_categories_on_template_slug'
    add_index :categories, %i[user_id slug], unique: true, where: 'user_id IS NOT NULL', name: 'index_categories_on_user_id_and_slug'
  end

  def down
    remove_index :categories, name: 'index_categories_on_user_id_and_slug'
    remove_index :categories, name: 'index_categories_on_template_slug'
    remove_column :categories, :slug
  end

  private

  def unique_slug(name, id, index)
    base = name.to_s.parameterize.presence || 'category'
    suffix = index.zero? ? id.to_s.first(8) : "#{index}-#{id.to_s.first(8)}"
    "#{base}-#{suffix}"
  end
end
```

- [ ] **Step 5: Update Category model and serializers**

In `flowsync-api/app/models/category.rb`, add:

```ruby
validates :slug, presence: true, format: { with: /\A[a-z0-9]+(?:-[a-z0-9]+)*\z/ }
validates :slug, uniqueness: { scope: :user_id, case_sensitive: false }, if: -> { user_id.present? }
validate :template_slug_is_unique, if: -> { user_id.nil? }
scope :templates, -> { where(user_id: nil, is_system: true) }

def template_slug_is_unique
  return if slug.blank?

  duplicate = self.class.where(user_id: nil).where('LOWER(slug) = ?', slug.downcase)
  duplicate = duplicate.where.not(id:) if persisted?
  errors.add(:slug, 'already exists') if duplicate.exists?
end
```

Update `deletable?` to preserve current user-facing behavior:

```ruby
def deletable?
  user_id.present? && !is_system?
end
```

Update both category serializers to include `slug`.

- [ ] **Step 6: Copy slug and kind during registration**

In `flowsync-api/app/models/user.rb`, update `seed_system_categories`:

```ruby
categories.create!(
  name: cat.name,
  slug: cat.slug,
  icon: cat.icon,
  color: cat.color,
  kind: cat.kind,
  is_system: true
)
```

- [ ] **Step 7: Implement sync service**

Create `flowsync-api/app/services/admin/sync_system_categories_service.rb`:

```ruby
# frozen_string_literal: true

module Admin
  class SyncSystemCategoriesService
    Result = Struct.new(:created, :updated, keyword_init: true)

    def call
      created = 0
      updated = 0

      Category.transaction do
        templates = Category.templates.order(:kind, :name).to_a
        User.find_each do |user|
          templates.each do |template|
            copy = user.categories.find_or_initialize_by(slug: template.slug, is_system: true)
            copy.assign_attributes(name: template.name, icon: template.icon, color: template.color, kind: template.kind)
            copy.new_record? ? created += 1 : updated += 1 if copy.changed?
            copy.save! if copy.changed?
          end
        end
      end

      Result.new(created:, updated:)
    end
  end
end
```

- [ ] **Step 8: Add admin category routes, policy, serializer, controller**

Add routes:

```ruby
resources :categories, only: %i[index create update destroy] do
  collection { post :sync }
end
```

Create `Admin::CategoryPolicy` with admin-only CRUD and `Scope#resolve` returning `scope.templates`.

Create `Api::V1::Admin::CategorySerializer` with attributes `:name, :slug, :icon, :color, :kind, :is_system, :created_at, :updated_at`.

Create controller with `category_params = params.require(:category).permit(:name, :slug, :icon, :color, :kind)` and `destroy` guard:

```ruby
if Category.where.not(user_id: nil).where(is_system: true, slug: @category.slug).exists?
  render_unprocessable(base: ['template has synced user copies; keep the template'])
  return
end
```

- [ ] **Step 9: Run focused category specs**

Run: `cd flowsync-api && docker compose run --rm api bin/rails db:migrate RAILS_ENV=test`

Run: `cd flowsync-api && make test-command RSPEC_ARGS="spec/models/category_spec.rb spec/services/admin/sync_system_categories_service_spec.rb spec/requests/api/v1/admin/categories_spec.rb"`

Expected: PASS.

- [ ] **Step 10: Commit**

```bash
git add flowsync-api/db/migrate/009_add_slug_to_categories.rb flowsync-api/app/models/category.rb flowsync-api/app/models/user.rb flowsync-api/app/serializers/api/v1/category_serializer.rb flowsync-api/config/routes.rb flowsync-api/app/controllers/api/v1/admin/categories_controller.rb flowsync-api/app/policies/admin/category_policy.rb flowsync-api/app/serializers/api/v1/admin/category_serializer.rb flowsync-api/app/services/admin/sync_system_categories_service.rb flowsync-api/spec/models/category_spec.rb flowsync-api/spec/services/admin/sync_system_categories_service_spec.rb flowsync-api/spec/requests/api/v1/admin/categories_spec.rb flowsync-api/db/schema.rb
git commit -m "Add admin system category sync"
```

### Task 4: AI Client Model, Validation, And Admin API

**Files:**
- Create: `flowsync-api/db/migrate/010_create_ai_clients.rb`
- Create: `flowsync-api/app/models/ai_client.rb`
- Create: `flowsync-api/app/services/ai/client_url_validator.rb`
- Create: `flowsync-api/app/controllers/api/v1/admin/ai_clients_controller.rb`
- Create: `flowsync-api/app/policies/admin/ai_client_policy.rb`
- Create: `flowsync-api/app/serializers/api/v1/admin/ai_client_serializer.rb`
- Create: `flowsync-api/spec/factories/ai_clients.rb`
- Test: `flowsync-api/spec/models/ai_client_spec.rb`
- Test: `flowsync-api/spec/requests/api/v1/admin/ai_clients_spec.rb`

- [ ] **Step 1: Write model specs for AI client rules**

Create `flowsync-api/spec/models/ai_client_spec.rb` covering provider enum, encrypted `api_key`, `api_key_present`, `api_key_mask`, base URL requirements, bounds, `active` implies `enabled`, single active client, and activation transaction:

```ruby
it 'masks long and short API keys without exposing raw values' do
  long = build(:ai_client, api_key: 'sk-123456789')
  short = build(:ai_client, api_key: 'abc')

  expect(long.api_key_mask).to eq('sk-...6789')
  expect(short.api_key_mask).to eq('...bc')
end

it 'requires base_url for OpenAI-compatible clients' do
  client = build(:ai_client, provider: :openai_compatible, base_url: nil)
  expect(client).not_to be_valid
  expect(client.errors[:base_url]).to include("can't be blank")
end

it 'activates one enabled client and deactivates others' do
  first = create(:ai_client, enabled: true, active: true)
  second = create(:ai_client, enabled: true, active: false)

  second.activate!

  expect(first.reload).not_to be_active
  expect(second.reload).to be_active
end
```

- [ ] **Step 2: Write admin AI clients request specs**

Create `flowsync-api/spec/requests/api/v1/admin/ai_clients_spec.rb` covering admin-only access, create requires key, update blank key preserves existing key, raw key never appears in responses, disabling active returns `422`, deleting active returns `422`, activate disabled returns `422`, test success/failure responses:

```ruby
it 'does not return raw API keys' do
  client = create(:ai_client, api_key: 'sk-secret-1234')

  get "/api/v1/admin/ai_clients/#{client.id}", headers: auth_headers(admin)

  expect(response).to have_http_status(:ok)
  attrs = json_data[:data][:attributes]
  expect(attrs[:api_key_present]).to be(true)
  expect(attrs[:api_key_mask]).to eq('sk-...1234')
  expect(response.body).not_to include('sk-secret-1234')
end
```

- [ ] **Step 3: Run the failing AI client specs**

Run: `cd flowsync-api && make test-command RSPEC_ARGS="spec/models/ai_client_spec.rb spec/requests/api/v1/admin/ai_clients_spec.rb"`

Expected: missing table/model/controller failures.

- [ ] **Step 4: Verify Rails encryption configuration**

Before adding `encrypts :api_key`, verify the app can boot with Active Record encryption keys in test:

Run: `cd flowsync-api && docker compose run --rm api bin/rails runner -e test "puts Rails.application.config.active_record.encryption.primary_key.present?"`

Expected: prints `true`. If it prints `false` or boot fails, add deterministic test/development encryption values through credentials or environment-backed Rails config before continuing. Do not hard-code production encryption keys in the repository.

- [ ] **Step 5: Add AI client migration**

Create `flowsync-api/db/migrate/010_create_ai_clients.rb`:

```ruby
# frozen_string_literal: true

class CreateAiClients < ActiveRecord::Migration[7.2]
  def change
    create_table :ai_clients, id: :uuid do |t|
      t.string :name, null: false
      t.integer :provider, null: false
      t.string :model, null: false
      t.string :base_url
      t.text :api_key_ciphertext, null: false
      t.boolean :enabled, null: false, default: true
      t.boolean :active, null: false, default: false
      t.integer :max_tokens, null: false, default: 1024
      t.decimal :temperature, precision: 3, scale: 2, null: false, default: 0.2
      t.integer :timeout_seconds, null: false, default: 30
      t.timestamps

      t.check_constraint 'NOT (active = TRUE AND enabled = FALSE)', name: 'ai_clients_active_requires_enabled'
    end

    add_index :ai_clients, :provider
    add_index :ai_clients, :active, unique: true, where: 'active = TRUE', name: 'index_ai_clients_on_single_active'
  end
end
```

- [ ] **Step 6: Implement URL validator**

Create `flowsync-api/app/services/ai/client_url_validator.rb`:

```ruby
# frozen_string_literal: true

require 'ipaddr'
require 'resolv'

module Ai
  class ClientUrlValidator
    BLOCKED_RANGES = %w[
      0.0.0.0/8 10.0.0.0/8 100.64.0.0/10 127.0.0.0/8 169.254.0.0/16
      172.16.0.0/12 192.0.0.0/24 192.0.2.0/24 192.168.0.0/16
      198.18.0.0/15 198.51.100.0/24 203.0.113.0/24 224.0.0.0/4
      240.0.0.0/4 ::/128 ::1/128 ::ffff:0:0/96 64:ff9b::/96
      100::/64 2001:db8::/32 fc00::/7 fe80::/10 ff00::/8
    ].map { |range| IPAddr.new(range) }.freeze

    def initialize(url, production: Rails.env.production?, allowlist: ENV.fetch('AI_CLIENT_ALLOWED_HOSTS', '').split(',').map(&:strip).reject(&:blank?))
      @url = url.to_s.strip
      @production = production
      @allowlist = allowlist
    end

    def normalize
      uri = URI.parse(@url)
      raise ArgumentError, 'must be http or https' unless %w[http https].include?(uri.scheme)
      raise ArgumentError, 'must use https in production' if @production && uri.scheme != 'https'
      raise ArgumentError, 'credentials are not allowed' if uri.userinfo.present?
      raise ArgumentError, 'host is required' if uri.host.blank?
      raise ArgumentError, 'host is not allowed' if @allowlist.any? && @allowlist.exclude?(uri.host)

      validate_host!(uri.host)
      uri.path = uri.path.delete_suffix('/')
      uri.query = nil
      uri.fragment = nil
      uri.to_s.delete_suffix('/')
    rescue URI::InvalidURIError => e
      raise ArgumentError, e.message
    end

    def validate_host!(host)
      raise ArgumentError, 'IP literal hosts are not allowed' if ip_literal?(host)

      Resolv.each_address(host) do |address|
        ip = IPAddr.new(address)
        raise ArgumentError, 'private or reserved hosts are not allowed' if BLOCKED_RANGES.any? { |range| range.include?(ip) }
      end
    rescue Resolv::ResolvError
      raise ArgumentError, 'host could not be resolved'
    end

    private

    def ip_literal?(host)
      IPAddr.new(host)
      true
    rescue ArgumentError
      false
    end
  end
end
```

- [ ] **Step 7: Implement AI client model**

Create `flowsync-api/app/models/ai_client.rb` with encrypted key, validations, and activation:

```ruby
# frozen_string_literal: true

class AiClient < ApplicationRecord
  encrypts :api_key

  enum :provider, { anthropic: 0, openai: 1, openai_compatible: 2 }

  validates :name, :provider, :model, presence: true
  validates :api_key, presence: true, on: :create
  validates :base_url, presence: true, if: :openai_compatible?
  validates :max_tokens, numericality: { only_integer: true, in: 1..8192 }
  validates :temperature, numericality: { greater_than_or_equal_to: 0.0, less_than_or_equal_to: 2.0 }
  validates :timeout_seconds, numericality: { only_integer: true, in: 1..60 }
  validate :active_requires_enabled
  validate :normalize_and_validate_base_url

  def self.active_enabled
    where(active: true, enabled: true).first
  end

  def api_key_present
    api_key.present?
  end

  def api_key_mask
    return nil if api_key.blank?
    return "...#{api_key.last(2)}" if api_key.length < 8

    "#{api_key.first(3)}...#{api_key.last(4)}"
  end

  def activate!
    raise ActiveRecord::RecordInvalid, self unless enabled?

    self.class.transaction do
      self.class.lock.to_a
      self.class.where.not(id:).update_all(active: false, updated_at: Time.current)
      update!(active: true)
    end
  end

  private

  def active_requires_enabled
    errors.add(:active, 'requires enabled client') if active? && !enabled?
  end

  def normalize_and_validate_base_url
    return if base_url.blank?

    self.base_url = Ai::ClientUrlValidator.new(base_url).normalize
  rescue ArgumentError => e
    errors.add(:base_url, e.message)
  end
end
```

- [ ] **Step 8: Add factory, routes, policy, serializer, controller**

Create `spec/factories/ai_clients.rb`:

```ruby
FactoryBot.define do
  factory :ai_client do
    name { 'Anthropic Production' }
    provider { :anthropic }
    model { 'claude-sonnet-4-20250514' }
    api_key { 'sk-test-123456789' }
    enabled { true }
    active { false }
    max_tokens { 1024 }
    temperature { 0.2 }
    timeout_seconds { 30 }
  end
end
```

Add routes:

```ruby
resources :ai_clients, except: %i[new edit] do
  member do
    post :activate
    post :test
  end
end
```

Create admin policy with admin-only CRUD/actions and scope `scope.all`.

Create serializer exposing only non-secret fields: `:name, :provider, :model, :base_url, :enabled, :active, :max_tokens, :temperature, :timeout_seconds, :api_key_present, :api_key_mask, :created_at, :updated_at`.

Create controller with `ai_client_params`, explicit `activate`, active delete/disable guards, and `test` delegating to `Ai::ProviderDispatcher.new(@ai_client).test`. Blank, omitted, or `nil` `api_key` must be stripped from update params before assigning attributes so the existing encrypted key is preserved without relying on encrypted attribute dirty tracking:

```ruby
def ai_client_params
  permitted = params.require(:ai_client).permit(:name, :provider, :model, :base_url, :api_key, :enabled, :active, :max_tokens, :temperature, :timeout_seconds)
  permitted.delete(:api_key) if action_name == 'update' && permitted[:api_key].blank?
  permitted
end
```

- [ ] **Step 9: Run focused AI client specs**

Run: `cd flowsync-api && docker compose run --rm api bin/rails db:migrate RAILS_ENV=test`

Run: `cd flowsync-api && make test-command RSPEC_ARGS="spec/models/ai_client_spec.rb spec/requests/api/v1/admin/ai_clients_spec.rb"`

Expected: PASS.

- [ ] **Step 10: Commit**

```bash
git add flowsync-api/db/migrate/010_create_ai_clients.rb flowsync-api/app/models/ai_client.rb flowsync-api/app/services/ai/client_url_validator.rb flowsync-api/app/controllers/api/v1/admin/ai_clients_controller.rb flowsync-api/app/policies/admin/ai_client_policy.rb flowsync-api/app/serializers/api/v1/admin/ai_client_serializer.rb flowsync-api/spec/factories/ai_clients.rb flowsync-api/spec/models/ai_client_spec.rb flowsync-api/spec/requests/api/v1/admin/ai_clients_spec.rb flowsync-api/config/routes.rb flowsync-api/db/schema.rb
git commit -m "Add admin AI client configuration API"
```

### Task 5: AI Provider Adapters And Prediction Flow

**Files:**
- Create: `flowsync-api/app/services/ai/errors.rb`
- Create: `flowsync-api/app/services/ai/provider_response.rb`
- Create: `flowsync-api/app/services/ai/provider_dispatcher.rb`
- Create: `flowsync-api/app/services/ai/adapters/anthropic_adapter.rb`
- Create: `flowsync-api/app/services/ai/adapters/openai_adapter.rb`
- Create: `flowsync-api/app/services/ai/adapters/openai_compatible_adapter.rb`
- Modify: `flowsync-api/app/services/ai/cash_flow_predictor_service.rb`
- Modify: `flowsync-api/app/jobs/ai_predict_job.rb`
- Modify: `flowsync-api/app/jobs/ai_predict_all_job.rb`
- Test: `flowsync-api/spec/services/ai/provider_dispatcher_spec.rb`
- Test: `flowsync-api/spec/services/ai/adapters/anthropic_adapter_spec.rb`
- Test: `flowsync-api/spec/services/ai/adapters/openai_adapter_spec.rb`
- Test: `flowsync-api/spec/services/ai/adapters/openai_compatible_adapter_spec.rb`
- Test: `flowsync-api/spec/services/ai/cash_flow_predictor_service_spec.rb`
- Test: `flowsync-api/spec/jobs/ai_predict_job_spec.rb`
- Test: `flowsync-api/spec/jobs/ai_predict_all_job_spec.rb`

- [ ] **Step 1: Write failing service specs for prediction behavior**

Add to `cash_flow_predictor_service_spec.rb`:

```ruby
it 'does not create a prediction when no active AI client exists' do
  before_count = Prediction.count

  expect {
    described_class.new(user).call
  }.to raise_error(Ai::NonRetryableProviderError, /active AI client/)

  expect(Prediction.count).to eq(before_count)
end

it 'creates a prediction only after valid provider JSON is parsed' do
  create(:ai_client, enabled: true, active: true)
  allow(Ai::ProviderDispatcher).to receive_message_chain(:new, :complete).and_return(
    '{"projected_balance":1000,"risk_score":0.2,"factors":[]}'
  )

  expect { described_class.new(user).call }.to change(Prediction, :count).by(1)
  expect(user.predictions.last).to be_low_risk
end
```

- [ ] **Step 2: Write adapter specs using Faraday stubs**

For each adapter, assert headers/payload/path and sanitized error mapping. Anthropic success example:

```ruby
stubs = Faraday::Adapter::Test::Stubs.new do |stub|
  stub.post('/v1/messages') do |env|
    expect(env.request_headers['x-api-key']).to eq(client.api_key)
    [200, { 'content-type' => 'application/json' }, { content: [{ type: 'text', text: '{"ok":true}' }] }.to_json]
  end
end

adapter = Ai::Adapters::AnthropicAdapter.new(client, connection: Faraday.new { |f| f.adapter :test, stubs })
expect(adapter.complete('prompt')).to eq('{"ok":true}')
```

- [ ] **Step 3: Run failing AI flow specs**

Run: `cd flowsync-api && make test-command RSPEC_ARGS="spec/services/ai spec/jobs/ai_predict_job_spec.rb spec/jobs/ai_predict_all_job_spec.rb"`

Expected: missing adapter/error classes and old Anthropic SDK behavior.

- [ ] **Step 4: Add typed AI errors and dispatcher**

Create `flowsync-api/app/services/ai/errors.rb`:

```ruby
# frozen_string_literal: true

module Ai
  class ProviderError < StandardError; end
  class RetryableProviderError < ProviderError; end
  class NonRetryableProviderError < ProviderError; end
end
```

Create dispatcher:

```ruby
module Ai
  class ProviderDispatcher
    def initialize(client = AiClient.active_enabled)
      @client = client
    end

    def complete(prompt)
      raise NonRetryableProviderError, 'missing active AI client' unless @client

      adapter.complete(prompt)
    end

    def test
      complete('Return {"ok":true} as JSON.')
      true
    end

    private

    def adapter
      case @client.provider
      when 'anthropic' then Adapters::AnthropicAdapter.new(@client)
      when 'openai' then Adapters::OpenaiAdapter.new(@client)
      when 'openai_compatible' then Adapters::OpenaiCompatibleAdapter.new(@client)
      else raise NonRetryableProviderError, 'unsupported AI provider'
      end
    end
  end
end
```

- [ ] **Step 5: Add Faraday adapters**

Use `Ai::Adapters::OpenaiAdapter` in `openai_adapter.rb` and `Ai::Adapters::OpenaiCompatibleAdapter` in `openai_compatible_adapter.rb`. Do not use `OpenAIAdapter` unless an `AI` acronym inflector is added first.

Implement adapters with:

```ruby
connection = Faraday.new(url: base_url) do |faraday|
  faraday.request :json
  faraday.response :json
  faraday.request :retry, max: 2, interval: 0.2, retry_statuses: [429, 500, 502, 503, 504]
  faraday.options.timeout = @client.timeout_seconds
  faraday.options.open_timeout = @client.timeout_seconds
end
```

Before each request, run:

```ruby
Ai::ClientUrlValidator.new(base_url).normalize
```

Map `Faraday::TimeoutError`, `Faraday::ConnectionFailed`, `429`, and `5xx` to `Ai::RetryableProviderError`; map `400`, `401`, `403`, bad response shape, and invalid JSON to `Ai::NonRetryableProviderError`. Error messages must include provider name and status, not headers, keys, or full response bodies.

- [ ] **Step 6: Update predictor service**

Change `call` so `Prediction` is created after parse succeeds:

```ruby
def call
  result = run_prediction

  prediction = @user.predictions.create!(
    predicted_for:      HORIZON_DAYS.days.from_now.to_date,
    projected_balance:  result[:projected_balance],
    risk_score:         result[:risk_score],
    factors:            result[:factors],
    status:             Prediction.status_from_score(result[:risk_score])
  )

  AlertJob.perform_later(@user.id, prediction.id) if prediction.high_risk?
  prediction
rescue Ai::ProviderError
  raise
rescue JSON::ParserError => e
  raise Ai::NonRetryableProviderError, "AI returned invalid JSON: #{e.message}"
end

def call_ai_api(prompt)
  Ai::ProviderDispatcher.new.complete(prompt)
end
```

- [ ] **Step 7: Update jobs for blocked users and typed retries**

In `AiPredictJob`:

```ruby
retry_on Ai::RetryableProviderError, wait: :polynomially_longer, attempts: 3
discard_on ActiveRecord::RecordNotFound
discard_on Ai::NonRetryableProviderError

def perform(user_id)
  user = User.find(user_id)
  return if user.blocked?

  Ai::CashFlowPredictorService.new(user).call
end
```

In `AiPredictAllJob`, add `.where(users: { blocked_at: nil })`.

- [ ] **Step 8: Run focused AI flow specs**

Run: `cd flowsync-api && make test-command RSPEC_ARGS="spec/services/ai spec/jobs/ai_predict_job_spec.rb spec/jobs/ai_predict_all_job_spec.rb"`

Expected: PASS.

- [ ] **Step 9: Commit**

```bash
git add flowsync-api/app/services/ai flowsync-api/app/jobs/ai_predict_job.rb flowsync-api/app/jobs/ai_predict_all_job.rb flowsync-api/spec/services/ai flowsync-api/spec/jobs/ai_predict_job_spec.rb flowsync-api/spec/jobs/ai_predict_all_job_spec.rb
git commit -m "Route predictions through active AI client"
```

### Task 6: Frontend Admin Routing, Types, And Layout

**Files:**
- Modify: `flowsync-web/src/router.tsx`
- Modify: `flowsync-web/src/layouts/Sidebar.tsx`
- Create: `flowsync-web/src/layouts/AdminLayout.tsx`
- Create: `flowsync-web/src/shared/components/AdminProtectedRoute.tsx`
- Modify: `flowsync-web/src/store/baseApi.ts`
- Modify: `flowsync-web/src/shared/types/models.types.ts`
- Modify: `flowsync-web/src/shared/types/api.types.ts`
- Test: `flowsync-web/src/shared/components/AdminProtectedRoute.test.tsx`

- [ ] **Step 1: Write admin route guard tests**

Create `AdminProtectedRoute.test.tsx` with three cases: unauthenticated redirects to `/login`, non-admin redirects to `/dashboard`, admin renders child content. Mock the auth slice state using the existing store test pattern from auth tests.

- [ ] **Step 2: Run failing frontend guard test**

Run: `cd flowsync-web && docker compose run --rm web npx vitest run src/shared/components/AdminProtectedRoute.test.tsx`

Expected: missing component.

- [ ] **Step 3: Add frontend types**

Update `User`:

```ts
role:       'user' | 'admin'
blocked_at: string | null
```

Update `Category`:

```ts
slug: string
```

Add:

```ts
export interface AiClient {
    name:            string
    provider:        'anthropic' | 'openai' | 'openai_compatible'
    model:           string
    base_url:        string | null
    enabled:         boolean
    active:          boolean
    max_tokens:      number
    temperature:     number
    timeout_seconds: number
    api_key_present: boolean
    api_key_mask:    string | null
    created_at:      string
    updated_at:      string
}
```

- [ ] **Step 4: Add RTK Query tags**

In `baseApi.ts`, extend `tagTypes` with:

```ts
'AdminUser', 'AdminCategory', 'AiClient'
```

- [ ] **Step 5: Implement admin route guard and layout**

Create `AdminProtectedRoute.tsx` using the existing auth state selectors/hook pattern. It must return `<Navigate to='/login' replace />` when unauthenticated and `<Navigate to='/dashboard' replace />` when `currentUser?.role !== 'admin'`.

Create `AdminLayout.tsx` with compact sidebar links to `/admin/users`, `/admin/categories`, `/admin/ai-clients`, and `/dashboard`, plus `<Outlet />`.

- [ ] **Step 6: Wire routes and sidebar**

Add lazy imports for admin pages and route tree:

```tsx
{
    element: (
        <AdminProtectedRoute>
            <AdminLayout />
        </AdminProtectedRoute>
    ),
    children: [
        { path: '/admin', element: <Navigate to='/admin/users' replace /> },
        { path: '/admin/users', element: wrap(<AdminUsersPage />) },
        { path: '/admin/categories', element: wrap(<AdminCategoriesPage />) },
        { path: '/admin/ai-clients', element: wrap(<AdminAiClientsPage />) },
    ],
}
```

In `Sidebar.tsx`, render an Admin navigation item only when `currentUser?.role === 'admin'`.

- [ ] **Step 7: Run guard test and typecheck**

Run: `cd flowsync-web && docker compose run --rm web npx vitest run src/shared/components/AdminProtectedRoute.test.tsx`

Run: `cd flowsync-web && docker compose run --rm web npm run build`

Expected: PASS.

- [ ] **Step 8: Commit**

```bash
git add flowsync-web/src/router.tsx flowsync-web/src/layouts/Sidebar.tsx flowsync-web/src/layouts/AdminLayout.tsx flowsync-web/src/shared/components/AdminProtectedRoute.tsx flowsync-web/src/store/baseApi.ts flowsync-web/src/shared/types/models.types.ts flowsync-web/src/shared/types/api.types.ts flowsync-web/src/shared/components/AdminProtectedRoute.test.tsx
git commit -m "Add admin frontend shell"
```

### Task 7: Frontend Admin Users Page

**Files:**
- Create: `flowsync-web/src/features/admin/adminUsersApi.ts`
- Create: `flowsync-web/src/features/admin/AdminUsersPage.tsx`
- Test: `flowsync-web/src/features/admin/AdminUsersPage.test.tsx`

- [ ] **Step 1: Write tests for filters, edit, block, unblock**

Create tests that mock RTK Query responses and assert:

```ts
expect(screen.getByRole('textbox', { name: /search/i })).toBeInTheDocument()
expect(screen.getByRole('button', { name: /block/i })).toBeInTheDocument()
expect(screen.getByRole('button', { name: /unblock/i })).toBeInTheDocument()
```

Confirm `window.confirm` is called before block/unblock and mutation hooks receive the selected user id.

- [ ] **Step 2: Add admin users API module**

Create endpoints:

```ts
getAdminUsers: builder.query<JsonApiCollection<AdminUser>, AdminUsersQuery | void>({
    query: (params) => ({ url: '/admin/users', params }),
    providesTags: ['AdminUser'],
})
getAdminUser: builder.query<JsonApiResource<AdminUser>, string>({ query: (id) => `/admin/users/${id}` })
updateAdminUser: builder.mutation<JsonApiResource<AdminUser>, { id: string, user: AdminUserUpdate }>({
    query: ({ id, user }) => ({ url: `/admin/users/${id}`, method: 'PATCH', body: { user } }),
    invalidatesTags: ['AdminUser'],
})
blockAdminUser: builder.mutation<JsonApiResource<AdminUser>, string>({
    query: (id) => ({ url: `/admin/users/${id}/block`, method: 'POST' }),
    invalidatesTags: ['AdminUser'],
})
unblockAdminUser: builder.mutation<JsonApiResource<AdminUser>, string>({
    query: (id) => ({ url: `/admin/users/${id}/unblock`, method: 'POST' }),
    invalidatesTags: ['AdminUser'],
})
```

- [ ] **Step 3: Implement page**

Build a dense table with filters `q`, `role`, `plan`, `blocked`, columns name/email, role, plan, status, created date, actions, and a right-side edit form for `full_name`, `email`, `phone`, `plan`, `role`. Show backend `422` and last-active-admin rejection near the form.

- [ ] **Step 4: Run focused tests**

Run: `cd flowsync-web && docker compose run --rm web npx vitest run src/features/admin/AdminUsersPage.test.tsx`

Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add flowsync-web/src/features/admin/adminUsersApi.ts flowsync-web/src/features/admin/AdminUsersPage.tsx flowsync-web/src/features/admin/AdminUsersPage.test.tsx
git commit -m "Add admin users page"
```

### Task 8: Frontend Admin Categories Page

**Files:**
- Create: `flowsync-web/src/features/admin/adminCategoriesApi.ts`
- Create: `flowsync-web/src/features/admin/AdminCategoriesPage.tsx`
- Test: `flowsync-web/src/features/admin/AdminCategoriesPage.test.tsx`

- [ ] **Step 1: Write tests for category CRUD and sync confirmation**

Assert fields `name`, `slug`, `icon`, `color`, `kind` render; sync button calls `window.confirm`; delete displays a `422` message when backend rejects deletion with synced copies.

- [ ] **Step 2: Add admin categories API module**

Create list/create/update/delete/sync endpoints under `/admin/categories`, all invalidating `AdminCategory`.

- [ ] **Step 3: Implement page**

Render system templates ordered/grouped by `kind`, form fields `name`, `slug`, `icon`, `color`, `kind`, and explicit `Sync to users` button with confirmation. Do not show custom user categories.

- [ ] **Step 4: Run focused tests**

Run: `cd flowsync-web && docker compose run --rm web npx vitest run src/features/admin/AdminCategoriesPage.test.tsx`

Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add flowsync-web/src/features/admin/adminCategoriesApi.ts flowsync-web/src/features/admin/AdminCategoriesPage.tsx flowsync-web/src/features/admin/AdminCategoriesPage.test.tsx
git commit -m "Add admin categories page"
```

### Task 9: Frontend Admin AI Clients Page

**Files:**
- Create: `flowsync-web/src/features/admin/adminAiClientsApi.ts`
- Create: `flowsync-web/src/features/admin/AdminAiClientsPage.tsx`
- Test: `flowsync-web/src/features/admin/AdminAiClientsPage.test.tsx`

- [ ] **Step 1: Write tests for provider form validation and actions**

Assert `openai_compatible` requires `base_url`, edit leaves `api_key` blank, `api_key_mask` displays instead of raw key, activate is disabled for disabled clients, and test/delete actions call confirmation where appropriate.

- [ ] **Step 2: Add admin AI clients API module**

Create list/show/create/update/delete/activate/test API endpoints under `/admin/ai_clients`, invalidating `AiClient`. This is the RTK Query API path relative to the existing `/api/v1` base URL; the browser route remains `/admin/ai-clients`.

- [ ] **Step 3: Implement page**

Render columns name, provider, model, base URL, enabled, active, key status, updated date. Form fields: `name`, `provider`, `model`, `base_url`, `api_key`, `enabled`, `max_tokens`, `temperature`, `timeout_seconds`. Keep `api_key` blank on edit and send it only when nonblank. Show sanitized test failures.

- [ ] **Step 4: Run focused tests**

Run: `cd flowsync-web && docker compose run --rm web npx vitest run src/features/admin/AdminAiClientsPage.test.tsx`

Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add flowsync-web/src/features/admin/adminAiClientsApi.ts flowsync-web/src/features/admin/AdminAiClientsPage.tsx flowsync-web/src/features/admin/AdminAiClientsPage.test.tsx
git commit -m "Add admin AI clients page"
```

### Task 10: Full Regression, Documentation Note, And Cleanup

**Files:**
- Modify: `flowsync-api/docs/superpowers/plans/2026-05-22-admin-panel-ai-clients.md` only if implementation discoveries require plan correction.
- Modify: `flowsync-api/README.md` or `flowsync-api/docs/admin.md` if a docs location exists; otherwise create `flowsync-api/docs/admin.md`.

- [ ] **Step 1: Document first-admin provisioning**

Add this content:

````markdown
# Admin Operations

Promote an existing user to admin:

```bash
docker compose run --rm api bin/rails "admin:promote[user@example.com]"
```

Promote and unblock explicitly:

```bash
docker compose run --rm api bin/rails "admin:promote[user@example.com,true]"
```

The task refuses blank emails, fails when the user does not exist, and does not print secrets.
````

- [ ] **Step 2: Run backend test and lint suite**

Run: `cd flowsync-api && make test`

Run: `cd flowsync-api && make lint`

Expected: PASS.

- [ ] **Step 3: Run frontend test, build, and lint suite**

Run: `cd flowsync-web && docker compose run --rm web npx vitest run`

Run: `cd flowsync-web && docker compose run --rm web npm run build`

Run: `cd flowsync-web && docker compose run --rm web npm run lint`

Expected: PASS.

- [ ] **Step 4: Inspect generated schema and lockfile changes**

Run: `git diff --stat`

Run: `git diff -- flowsync-api/db/schema.rb flowsync-api/Gemfile.lock flowsync-web/package-lock.json`

Expected: schema includes `users.role`, `users.blocked_at`, `categories.slug`, `ai_clients`; lockfiles change only if dependencies were intentionally added or removed.

- [ ] **Step 5: Final commit**

```bash
git add flowsync-api/docs/admin.md flowsync-api flowsync-web
git commit -m "Add admin panel and AI clients"
```

---

## Self-Review Checklist

- Spec coverage:
  - User management: Tasks 1, 2, 6, 7.
  - System category templates and explicit sync: Tasks 3, 6, 8.
  - AI clients and globally active prediction routing: Tasks 4, 5, 6, 9.
  - Blocked login, blocked authenticated requests, blocked jobs: Tasks 1 and 5.
  - Last active admin protection and first admin provisioning: Tasks 2 and 10.
  - API response shapes and pagination: Tasks 2, 3, 4.
  - Frontend guard/layout/pages: Tasks 6, 7, 8, 9.

- Placeholder scan:
  - No placeholder markers, generic "handle errors", or unbound "write tests" steps remain. Where implementation is large, the plan gives concrete class names, paths, request examples, validation rules, and commands.

- Type consistency:
  - Backend uses `AiClient`, `Ai::ProviderDispatcher`, `Ai::RetryableProviderError`, and `Ai::NonRetryableProviderError` consistently.
  - Frontend uses cache tags `AdminUser`, `AdminCategory`, and `AiClient` consistently with RTK Query modules.
  - Category identity is consistently `slug`; user-facing and admin serializers both expose it.
