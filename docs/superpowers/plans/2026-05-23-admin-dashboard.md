# Admin Dashboard Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add a minimal operational admin dashboard at `/admin` with seven cards backed by one read-only admin API endpoint.

**Architecture:** Rails exposes `GET /api/v1/admin/dashboard` through the existing admin namespace, Pundit authorization, a focused stats service, and a JSON:API serializer. React adds one RTK Query endpoint and one compact dashboard page, then makes `/admin` render that page and adds a Dashboard nav item. The endpoint uses live counts only; no analytics cache, background jobs, charts, or attention lists.

**Tech Stack:** Rails 7.2, Ruby 3.3, Devise JWT, Pundit, JSONAPI::Serializer, RSpec, React, TypeScript, Vite, React Router, Redux Toolkit Query, Vitest, React Testing Library, Tailwind CSS, lucide-react.

---

## File Structure

Backend files to create:

- `flowsync-api/app/services/admin/dashboard_stats_service.rb`: computes the seven live operational metrics.
- `flowsync-api/app/serializers/api/v1/admin/dashboard_serializer.rb`: renders the dashboard JSON:API resource and a safe active AI client payload.
- `flowsync-api/app/policies/admin/dashboard_policy.rb`: authorizes dashboard `show` access for admins.
- `flowsync-api/app/controllers/api/v1/admin/dashboard_controller.rb`: read-only endpoint controller.
- `flowsync-api/spec/services/admin/dashboard_stats_service_spec.rb`: service-level count semantics.
- `flowsync-api/spec/requests/api/v1/admin/dashboard_spec.rb`: auth, authorization, response shape, and endpoint behavior.

Backend files to modify:

- `flowsync-api/config/routes.rb`: add the singular dashboard route inside `api/v1/admin`.

Frontend files to create:

- `flowsync-web/src/features/admin/adminDashboardApi.ts`: RTK Query endpoint and TypeScript response types.
- `flowsync-web/src/features/admin/AdminDashboardPage.tsx`: responsive seven-card dashboard page.
- `flowsync-web/src/features/admin/AdminDashboardPage.test.tsx`: loading, success, zero, no-AI-client, and error states.
- `flowsync-web/src/router.test.tsx`: route config check that `/admin` renders content instead of redirecting to users.
- `flowsync-web/src/layouts/AdminLayout.test.tsx`: dashboard nav presence and exact active state.

Frontend files to modify:

- `flowsync-web/src/router.tsx`: lazy-load the dashboard page and make `/admin` render it.
- `flowsync-web/src/layouts/AdminLayout.tsx`: add Dashboard as the first nav item with a lucide icon.

---

### Task 1: Backend Dashboard Stats Service

**Files:**
- Create: `flowsync-api/spec/services/admin/dashboard_stats_service_spec.rb`
- Create: `flowsync-api/app/services/admin/dashboard_stats_service.rb`

- [ ] **Step 1: Write the failing service spec**

Create `flowsync-api/spec/services/admin/dashboard_stats_service_spec.rb`:

```ruby
# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Admin::DashboardStatsService do
  describe '#call' do
    it 'returns operational counts and the active enabled AI client' do
      active_user = create(:user)
      blocked_user = create(:user, :blocked)
      synced_account = create(:account, :synced, user: active_user)
      stale_account = create(:account, :needs_sync, user: blocked_user)
      category = create(:category, user: active_user)
      active_client = create(:ai_client, active: true, enabled: true, name: 'Production OpenAI', provider: :openai, model: 'gpt-4.1-mini')
      create(:ai_client, active: false, enabled: true)

      create(:transaction, account: synced_account, category:)
      create(:transaction, account: synced_account, category: nil)
      create(:transaction, account: stale_account, category: nil)

      result = described_class.new.call

      expect(result).to include(
        total_users: 2,
        active_users: 1,
        blocked_users: 1,
        connected_accounts: 2,
        accounts_needing_sync: 1,
        uncategorized_transactions: 2,
        active_ai_client: active_client
      )
    end

    it 'returns nil active AI client when no enabled client is active' do
      create(:ai_client, active: false, enabled: true)

      expect(described_class.new.call[:active_ai_client]).to be_nil
    end
  end
end
```

- [ ] **Step 2: Run the focused spec and verify it fails**

Run:

```bash
cd flowsync-api && make test-command RSPEC_ARGS="spec/services/admin/dashboard_stats_service_spec.rb"
```

Expected: FAIL with `uninitialized constant Admin::DashboardStatsService`.

- [ ] **Step 3: Implement the service**

Create `flowsync-api/app/services/admin/dashboard_stats_service.rb`:

```ruby
# frozen_string_literal: true

module Admin
  class DashboardStatsService
    def call
      {
        total_users: User.count,
        active_users: User.where(blocked_at: nil).count,
        blocked_users: User.where.not(blocked_at: nil).count,
        connected_accounts: Account.count,
        accounts_needing_sync: Account.needs_sync.count,
        uncategorized_transactions: Transaction.uncategorized.count,
        active_ai_client: AiClient.active_enabled
      }
    end
  end
end
```

- [ ] **Step 4: Run the service spec and verify it passes**

Run:

```bash
cd flowsync-api && make test-command RSPEC_ARGS="spec/services/admin/dashboard_stats_service_spec.rb"
```

Expected: PASS.

- [ ] **Step 5: Commit the backend service**

Run:

```bash
cd flowsync-api
git add app/services/admin/dashboard_stats_service.rb spec/services/admin/dashboard_stats_service_spec.rb
git commit -m "Add admin dashboard stats service"
```

---

### Task 2: Backend Dashboard Endpoint

**Files:**
- Create: `flowsync-api/spec/requests/api/v1/admin/dashboard_spec.rb`
- Create: `flowsync-api/app/serializers/api/v1/admin/dashboard_serializer.rb`
- Create: `flowsync-api/app/policies/admin/dashboard_policy.rb`
- Create: `flowsync-api/app/controllers/api/v1/admin/dashboard_controller.rb`
- Modify: `flowsync-api/config/routes.rb`

- [ ] **Step 1: Write the failing request spec**

Create `flowsync-api/spec/requests/api/v1/admin/dashboard_spec.rb`:

```ruby
# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Api::V1::Admin::Dashboard', type: :request do
  let(:admin) { create(:user, :admin) }
  let(:regular_user) { create(:user) }

  describe 'GET /api/v1/admin/dashboard' do
    it 'requires authentication' do
      get '/api/v1/admin/dashboard'

      expect(response).to have_http_status(:unauthorized)
    end

    it 'forbids non-admin users' do
      get '/api/v1/admin/dashboard', headers: auth_headers(regular_user)

      expect(response).to have_http_status(:forbidden)
    end

    it 'forbids blocked admins' do
      admin.update!(blocked_at: Time.current)

      get '/api/v1/admin/dashboard', headers: auth_headers(admin)

      expect(response).to have_http_status(:forbidden)
    end

    it 'returns the dashboard metrics for admins' do
      active_user = create(:user)
      blocked_user = create(:user, :blocked)
      synced_account = create(:account, :synced, user: active_user)
      stale_account = create(:account, :needs_sync, user: blocked_user)
      category = create(:category, user: active_user)
      create(:transaction, account: synced_account, category:)
      create(:transaction, account: synced_account, category: nil)
      create(:transaction, account: stale_account, category: nil)
      active_client = create(:ai_client, active: true, enabled: true, name: 'Production OpenAI', provider: :openai, model: 'gpt-4.1-mini')

      get '/api/v1/admin/dashboard', headers: auth_headers(admin)

      expect(response).to have_http_status(:ok)
      expect(json_data).to include(id: 'dashboard', type: 'admin_dashboard')
      expect(json_data[:attributes]).to include(
        total_users: 3,
        active_users: 2,
        blocked_users: 1,
        connected_accounts: 2,
        accounts_needing_sync: 1,
        uncategorized_transactions: 2
      )
      expect(json_data.dig(:attributes, :active_ai_client)).to include(
        id: active_client.id.to_s,
        name: 'Production OpenAI',
        provider: 'openai',
        model: 'gpt-4.1-mini',
        enabled: true
      )
      expect(json_data.dig(:attributes, :active_ai_client)).not_to include(:api_key_mask, :api_key_present)
    end

    it 'returns null active AI client when none is configured' do
      get '/api/v1/admin/dashboard', headers: auth_headers(admin)

      expect(response).to have_http_status(:ok)
      expect(json_data.dig(:attributes, :active_ai_client)).to be_nil
    end
  end
end
```

- [ ] **Step 2: Run the request spec and verify it fails on routing**

Run:

```bash
cd flowsync-api && make test-command RSPEC_ARGS="spec/requests/api/v1/admin/dashboard_spec.rb"
```

Expected: FAIL with routing/controller errors for `/api/v1/admin/dashboard`.

- [ ] **Step 3: Add the route**

Modify `flowsync-api/config/routes.rb` inside `namespace :admin do` before the existing resources:

```ruby
get 'dashboard', to: 'dashboard#show'
```

The admin namespace should start like this:

```ruby
namespace :admin do
  get 'dashboard', to: 'dashboard#show'

  resources :users, only: %i[index show update] do
    member do
      post :block
      post :unblock
    end
  end
```

- [ ] **Step 4: Add the dashboard policy**

Create `flowsync-api/app/policies/admin/dashboard_policy.rb`:

```ruby
# frozen_string_literal: true

module Admin
  class DashboardPolicy < ApplicationPolicy
    def show? = user.admin?
  end
end
```

- [ ] **Step 5: Add the dashboard serializer**

Create `flowsync-api/app/serializers/api/v1/admin/dashboard_serializer.rb`:

```ruby
# frozen_string_literal: true

module Api
  module V1
    module Admin
      class DashboardSerializer
        include JSONAPI::Serializer

        set_id { 'dashboard' }
        set_type :admin_dashboard

        attribute :total_users do |stats|
          stats[:total_users]
        end

        attribute :active_users do |stats|
          stats[:active_users]
        end

        attribute :blocked_users do |stats|
          stats[:blocked_users]
        end

        attribute :connected_accounts do |stats|
          stats[:connected_accounts]
        end

        attribute :accounts_needing_sync do |stats|
          stats[:accounts_needing_sync]
        end

        attribute :uncategorized_transactions do |stats|
          stats[:uncategorized_transactions]
        end

        attribute :active_ai_client do |stats|
          client = stats[:active_ai_client]
          next nil if client.blank?

          {
            id: client.id.to_s,
            name: client.name,
            provider: client.provider,
            model: client.model,
            enabled: client.enabled
          }
        end
      end
    end
  end
end
```

- [ ] **Step 6: Add the controller**

Create `flowsync-api/app/controllers/api/v1/admin/dashboard_controller.rb`:

```ruby
# frozen_string_literal: true

module Api
  module V1
    module Admin
      class DashboardController < BaseController
        def show
          authorize [:admin, :dashboard]

          stats = ::Admin::DashboardStatsService.new.call
          render json: Api::V1::Admin::DashboardSerializer.new(stats).serializable_hash
        end
      end
    end
  end
end
```

- [ ] **Step 7: Run the endpoint specs and fix only endpoint-related failures**

Run:

```bash
cd flowsync-api && make test-command RSPEC_ARGS="spec/requests/api/v1/admin/dashboard_spec.rb spec/services/admin/dashboard_stats_service_spec.rb"
```

Expected: PASS. If `authorize [:admin, :dashboard]` does not resolve the policy in this app, adjust to a small policy target object or class, but keep the request spec behavior unchanged.

- [ ] **Step 8: Run the full admin request specs**

Run:

```bash
cd flowsync-api && make test-command RSPEC_ARGS="spec/requests/api/v1/admin"
```

Expected: PASS.

- [ ] **Step 9: Commit the backend endpoint**

Run:

```bash
cd flowsync-api
git add config/routes.rb app/controllers/api/v1/admin/dashboard_controller.rb app/policies/admin/dashboard_policy.rb app/serializers/api/v1/admin/dashboard_serializer.rb spec/requests/api/v1/admin/dashboard_spec.rb
git commit -m "Add admin dashboard endpoint"
```

---

### Task 3: Frontend Dashboard API And Page

**Files:**
- Create: `flowsync-web/src/features/admin/adminDashboardApi.ts`
- Create: `flowsync-web/src/features/admin/AdminDashboardPage.tsx`
- Create: `flowsync-web/src/features/admin/AdminDashboardPage.test.tsx`

- [ ] **Step 1: Write the failing page tests**

Create `flowsync-web/src/features/admin/AdminDashboardPage.test.tsx`:

```tsx
import { beforeEach, describe, expect, it, vi } from 'vitest'
import { render, screen } from '@testing-library/react'
import AdminDashboardPage from '@/features/admin/AdminDashboardPage'

const mocks = vi.hoisted(() => ({
    useGetAdminDashboardQuery: vi.fn(),
}))

const successState = {
    isLoading: false,
    isError:   false,
    data: {
        data: {
            id:   'dashboard',
            type: 'admin_dashboard',
            attributes: {
                total_users:                  10,
                active_users:                 8,
                blocked_users:                2,
                connected_accounts:           4,
                accounts_needing_sync:        1,
                uncategorized_transactions:   0,
                active_ai_client: {
                    id:       '1',
                    name:     'Production OpenAI',
                    provider: 'openai',
                    model:    'gpt-4.1-mini',
                    enabled:  true,
                },
            },
        },
    },
}

vi.mock('@/features/admin/adminDashboardApi', () => ({
    useGetAdminDashboardQuery: () => mocks.useGetAdminDashboardQuery(),
}))

describe('AdminDashboardPage', () => {
    beforeEach(() => {
        mocks.useGetAdminDashboardQuery.mockReturnValue(successState)
    })

    it('renders all dashboard cards from API data', () => {
        render(<AdminDashboardPage />)

        expect(screen.getByText('Total users')).toBeInTheDocument()
        expect(screen.getByText('10')).toBeInTheDocument()
        expect(screen.getByText('Active users')).toBeInTheDocument()
        expect(screen.getByText('8')).toBeInTheDocument()
        expect(screen.getByText('Blocked users')).toBeInTheDocument()
        expect(screen.getByText('2')).toBeInTheDocument()
        expect(screen.getByText('Connected accounts')).toBeInTheDocument()
        expect(screen.getByText('4')).toBeInTheDocument()
        expect(screen.getByText('Accounts needing sync')).toBeInTheDocument()
        expect(screen.getByText('1')).toBeInTheDocument()
        expect(screen.getByText('Uncategorized transactions')).toBeInTheDocument()
        expect(screen.getByText('0')).toBeInTheDocument()
        expect(screen.getByText('Production OpenAI')).toBeInTheDocument()
        expect(screen.getByText('openai / gpt-4.1-mini')).toBeInTheDocument()
    })

    it('renders loading state', () => {
        mocks.useGetAdminDashboardQuery.mockReturnValue({
            isLoading: true,
            isError:   false,
            data:      undefined,
        })

        render(<AdminDashboardPage />)

        expect(screen.getByText('Loading dashboard...')).toBeInTheDocument()
    })

    it('renders error state', () => {
        mocks.useGetAdminDashboardQuery.mockReturnValue({
            isLoading: false,
            isError:   true,
            data:      undefined,
        })

        render(<AdminDashboardPage />)

        expect(screen.getByText('Failed to load dashboard')).toBeInTheDocument()
    })

    it('renders not configured when no active AI client exists', () => {
        mocks.useGetAdminDashboardQuery.mockReturnValue({
            isLoading: false,
            isError:   false,
            data: {
                data: {
                    id:   'dashboard',
                    type: 'admin_dashboard',
                    attributes: {
                        total_users:                0,
                        active_users:               0,
                        blocked_users:              0,
                        connected_accounts:         0,
                        accounts_needing_sync:      0,
                        uncategorized_transactions: 0,
                        active_ai_client:           null,
                    },
                },
            },
        })

        render(<AdminDashboardPage />)

        expect(screen.getByText('Not configured')).toBeInTheDocument()
        expect(screen.getAllByText('0')).toHaveLength(6)
    })
})
```

- [ ] **Step 2: Run the page test and verify it fails**

Run:

```bash
cd flowsync-web && docker compose run --rm web npx vitest run src/features/admin/AdminDashboardPage.test.tsx
```

Expected: FAIL with missing `AdminDashboardPage` or `adminDashboardApi`.

- [ ] **Step 3: Add the dashboard RTK Query module**

Create `flowsync-web/src/features/admin/adminDashboardApi.ts`:

```ts
import { baseApi } from '@/store/baseApi'
import type { JsonApiResource } from '@/shared/types/api.types'

export interface AdminDashboardAiClient {
    id:       string
    name:     string
    provider: string
    model:    string
    enabled:  boolean
}

export interface AdminDashboard {
    total_users:                  number
    active_users:                 number
    blocked_users:                number
    connected_accounts:           number
    accounts_needing_sync:        number
    uncategorized_transactions:   number
    active_ai_client:             AdminDashboardAiClient | null
}

export const adminDashboardApi = baseApi.injectEndpoints({
    endpoints: (builder) => ({
        getAdminDashboard: builder.query<JsonApiResource<AdminDashboard>, void>({
            query: () => 'admin/dashboard',
        }),
    }),
})

export const {
    useGetAdminDashboardQuery,
} = adminDashboardApi
```

- [ ] **Step 4: Add the dashboard page**

Create `flowsync-web/src/features/admin/AdminDashboardPage.tsx`:

```tsx
import { Activity, AlertTriangle, Bot, CheckCircle2, RefreshCcw, Tags, Users } from 'lucide-react'
import { useGetAdminDashboardQuery, type AdminDashboard } from '@/features/admin/adminDashboardApi'
import Alert from '@/shared/components/ui/Alert'
import { Skeleton } from '@/shared/components/ui/Skeleton'

type StatCard = {
    label: string
    value: number
    icon:  typeof Users
}

const buildCards = (dashboard: AdminDashboard): StatCard[] => [
    { label: 'Total users', value: dashboard.total_users, icon: Users },
    { label: 'Active users', value: dashboard.active_users, icon: CheckCircle2 },
    { label: 'Blocked users', value: dashboard.blocked_users, icon: AlertTriangle },
    { label: 'Connected accounts', value: dashboard.connected_accounts, icon: Activity },
    { label: 'Accounts needing sync', value: dashboard.accounts_needing_sync, icon: RefreshCcw },
    { label: 'Uncategorized transactions', value: dashboard.uncategorized_transactions, icon: Tags },
]

function LoadingGrid() {
    return (
        <div className='grid gap-4 sm:grid-cols-2 xl:grid-cols-3'>
            {Array.from({ length: 7 }).map((_, index) => (
                <div key={index} className='rounded-md border border-gray-200 bg-white p-4'>
                    <Skeleton className='mb-4 h-4 w-32' />
                    <Skeleton className='h-8 w-20' />
                </div>
            ))}
        </div>
    )
}

export default function AdminDashboardPage() {
    const { data, isLoading, isError } = useGetAdminDashboardQuery()
    const dashboard = data?.data.attributes

    if (isLoading) {
        return (
            <section className='space-y-4'>
                <h2 className='text-lg font-semibold'>Dashboard</h2>
                <p className='text-sm text-gray-500'>Loading dashboard...</p>
                <LoadingGrid />
            </section>
        )
    }

    if (isError || !dashboard) {
        return (
            <section className='space-y-4'>
                <h2 className='text-lg font-semibold'>Dashboard</h2>
                <Alert variant='error' message='Failed to load dashboard' />
            </section>
        )
    }

    const cards = buildCards(dashboard)

    return (
        <section className='space-y-4'>
            <h2 className='text-lg font-semibold'>Dashboard</h2>

            <div className='grid gap-4 sm:grid-cols-2 xl:grid-cols-3'>
                {cards.map(({ label, value, icon: Icon }) => (
                    <article key={label} className='rounded-md border border-gray-200 bg-white p-4'>
                        <div className='mb-3 flex items-center justify-between gap-3'>
                            <h3 className='text-sm font-medium text-gray-600'>{label}</h3>
                            <Icon size={18} className='text-gray-400' />
                        </div>
                        <p className='text-2xl font-semibold text-gray-900'>{value}</p>
                    </article>
                ))}

                <article className='rounded-md border border-gray-200 bg-white p-4'>
                    <div className='mb-3 flex items-center justify-between gap-3'>
                        <h3 className='text-sm font-medium text-gray-600'>Active AI client</h3>
                        <Bot size={18} className='text-gray-400' />
                    </div>
                    {dashboard.active_ai_client ? (
                        <div>
                            <p className='text-base font-semibold text-gray-900'>{dashboard.active_ai_client.name}</p>
                            <p className='mt-1 text-sm text-gray-500'>
                                {dashboard.active_ai_client.provider} / {dashboard.active_ai_client.model}
                            </p>
                        </div>
                    ) : (
                        <p className='text-base font-semibold text-gray-900'>Not configured</p>
                    )}
                </article>
            </div>
        </section>
    )
}
```

- [ ] **Step 5: Run the page test and verify it passes**

Run:

```bash
cd flowsync-web && docker compose run --rm web npx vitest run src/features/admin/AdminDashboardPage.test.tsx
```

Expected: PASS.

- [ ] **Step 6: Commit the frontend dashboard page**

Run:

```bash
cd flowsync-web
git add src/features/admin/adminDashboardApi.ts src/features/admin/AdminDashboardPage.tsx src/features/admin/AdminDashboardPage.test.tsx
git commit -m "Add admin dashboard page"
```

---

### Task 4: Admin Route, Navigation, And Verification

**Files:**
- Modify: `flowsync-web/src/router.tsx`
- Modify: `flowsync-web/src/layouts/AdminLayout.tsx`
- Create: `flowsync-web/src/router.test.tsx`
- Create: `flowsync-web/src/layouts/AdminLayout.test.tsx`

- [ ] **Step 1: Update router lazy import**

Modify `flowsync-web/src/router.tsx` near the existing admin imports:

```tsx
const AdminDashboardPage = lazy(() => import('@/features/admin/AdminDashboardPage'))
const AdminUsersPage  = lazy(() => import('@/features/admin/AdminUsersPage'))
const AdminCategoriesPage = lazy(() => import('@/features/admin/AdminCategoriesPage'))
const AdminAiClientsPage = lazy(() => import('@/features/admin/AdminAiClientsPage'))
```

- [ ] **Step 2: Make `/admin` render the dashboard**

Modify the admin route children in `flowsync-web/src/router.tsx`:

```tsx
children: [
    { path: '/admin',            element: wrap(<AdminDashboardPage />) },
    { path: '/admin/users',      element: wrap(<AdminUsersPage />) },
    { path: '/admin/categories', element: wrap(<AdminCategoriesPage />) },
    { path: '/admin/ai-clients', element: wrap(<AdminAiClientsPage />) },
],
```

Do not keep the old `/admin` redirect to `/admin/users`.

- [ ] **Step 3: Add Dashboard to the admin nav**

Modify `flowsync-web/src/layouts/AdminLayout.tsx` imports:

```tsx
import { ArrowLeft, Bot, LayoutDashboard, Tags, Users } from 'lucide-react'
```

Modify `ADMIN_LINKS`:

```tsx
const ADMIN_LINKS = [
    { to: '/admin', icon: LayoutDashboard, label: 'Dashboard', end: true },
    { to: '/admin/users', icon: Users, label: 'Users', end: false },
    { to: '/admin/categories', icon: Tags, label: 'Categories', end: false },
    { to: '/admin/ai-clients', icon: Bot, label: 'AI Clients', end: false },
] as const
```

- [ ] **Step 4: Make admin nav use exact matching for Dashboard**

Modify the `ADMIN_LINKS.map` destructuring and `NavLink` props in `flowsync-web/src/layouts/AdminLayout.tsx`:

```tsx
{ADMIN_LINKS.map(({ to, icon: Icon, label, end }) => (
    <NavLink
        key={to}
        to={to}
        end={end}
        className={({ isActive }) => cn(
            'inline-flex items-center gap-2 rounded-md px-3 py-2 text-sm whitespace-nowrap',
            isActive
                ? 'bg-brand-light font-medium text-brand-dark'
                : 'text-gray-600 hover:bg-white hover:text-gray-900'
        )}
    >
        <Icon size={16} />
        {label}
    </NavLink>
))}
```

- [ ] **Step 5: Add AdminLayout navigation tests**

Create `flowsync-web/src/layouts/AdminLayout.test.tsx`:

```tsx
import { describe, expect, it } from 'vitest'
import { render, screen } from '@testing-library/react'
import { MemoryRouter, Route, Routes } from 'react-router-dom'
import AdminLayout from '@/layouts/AdminLayout'

const renderLayout = (initialEntry: string) => {
    render(
        <MemoryRouter initialEntries={[initialEntry]}>
            <Routes>
                <Route path='/admin' element={<AdminLayout />}>
                    <Route index element={<div>Dashboard page</div>} />
                    <Route path='users' element={<div>Users page</div>} />
                </Route>
            </Routes>
        </MemoryRouter>
    )
}

describe('AdminLayout', () => {
    it('renders the dashboard nav item and dashboard route outlet', () => {
        renderLayout('/admin')

        const dashboardLink = screen.getAllByRole('link', { name: 'Dashboard' })
            .find((link) => link.getAttribute('href') === '/admin')

        expect(dashboardLink).toBeInTheDocument()
        expect(screen.getByText('Dashboard page')).toBeInTheDocument()
    })

    it('does not keep the dashboard nav item active on nested admin pages', () => {
        renderLayout('/admin/users')

        const dashboardLink = screen.getAllByRole('link', { name: 'Dashboard' })
            .find((link) => link.getAttribute('href') === '/admin')
        const usersLink = screen.getByRole('link', { name: 'Users' })

        expect(dashboardLink).toBeInTheDocument()
        expect(dashboardLink?.className).not.toContain('bg-brand-light')
        expect(usersLink.className).toContain('bg-brand-light')
        expect(screen.getByText('Users page')).toBeInTheDocument()
    })
})
```

- [ ] **Step 6: Add router config test for `/admin`**

Create `flowsync-web/src/router.test.tsx`:

```tsx
import { describe, expect, it } from 'vitest'
import { Navigate } from 'react-router-dom'
import { router } from '@/router'

const adminChildren = () => {
    const adminRouteGroup = router.routes.find((route) =>
        route.children?.some((child) => child.path === '/admin')
    )

    return adminRouteGroup?.children ?? []
}

describe('router admin routes', () => {
    it('renders the admin dashboard at /admin instead of redirecting to users', () => {
        const adminRoute = adminChildren().find((route) => route.path === '/admin')

        expect(adminRoute?.element).toBeDefined()
        expect((adminRoute?.element as { type?: unknown }).type).not.toBe(Navigate)
    })

    it('keeps existing admin management routes', () => {
        const paths = adminChildren().map((route) => route.path)

        expect(paths).toEqual(expect.arrayContaining([
            '/admin',
            '/admin/users',
            '/admin/categories',
            '/admin/ai-clients',
        ]))
    })
})
```

This test intentionally inspects the exported router configuration. It should fail if `/admin` remains `<Navigate to='/admin/users' replace />`.

- [ ] **Step 7: Run focused frontend tests**

Run:

```bash
cd flowsync-web && docker compose run --rm web npx vitest run src/features/admin/AdminDashboardPage.test.tsx src/layouts/AdminLayout.test.tsx src/router.test.tsx src/shared/components/AdminProtectedRoute.test.tsx
```

Expected: PASS.

- [ ] **Step 8: Run frontend lint**

Run:

```bash
cd flowsync-web && docker compose run --rm web npm run lint
```

Expected: PASS.

- [ ] **Step 9: Run backend focused tests**

Run:

```bash
cd flowsync-api && make test-command RSPEC_ARGS="spec/services/admin/dashboard_stats_service_spec.rb spec/requests/api/v1/admin/dashboard_spec.rb spec/requests/api/v1/admin"
```

Expected: PASS.

- [ ] **Step 10: Run backend lint**

Run:

```bash
cd flowsync-api && make lint
```

Expected: PASS.

- [ ] **Step 11: Commit route and nav changes**

Run:

```bash
cd flowsync-web
git add src/router.tsx src/router.test.tsx src/layouts/AdminLayout.tsx src/layouts/AdminLayout.test.tsx
git commit -m "Route admin dashboard"
```

---

## Final Verification

- [ ] **Step 1: Run full backend test suite**

Run:

```bash
cd flowsync-api && make test
```

Expected: PASS.

- [ ] **Step 2: Run full frontend test suite**

Run:

```bash
cd flowsync-web && docker compose run --rm web npx vitest run
```

Expected: PASS.

- [ ] **Step 3: Run frontend build**

Run:

```bash
cd flowsync-web && docker compose run --rm web npm run build
```

Expected: PASS.

- [ ] **Step 4: Review final git status in both repos**

Run:

```bash
cd flowsync-api && git status --short
cd ../flowsync-web && git status --short
```

Expected: no unstaged implementation changes. If generated files or unrelated user changes appear, do not revert them; report them separately.
