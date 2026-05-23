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

    it 'forbids blocked admins' do
      admin.update!(blocked_at: Time.current)

      get '/api/v1/admin/users', headers: auth_headers(admin)

      expect(response).to have_http_status(:forbidden)
    end

    it 'returns filtered users with pagination metadata' do
      create(:user, :admin, full_name: 'Alice Admin', role: :admin, plan: :pro)
      create(:user, full_name: 'Bob User', role: :user, plan: :free)

      get '/api/v1/admin/users',
          params:  { q: 'alice', role: 'admin', plan: 'pro', page: 1, per_page: 10 },
          headers: auth_headers(admin)

      expect(response).to have_http_status(:ok)
      expect(json_data.length).to eq(1)
      expect(json_data.first[:attributes]).to include(full_name: 'Alice Admin', role: 'admin', plan: 'pro')
      expect(json_meta).to include(:total, :page, :per_page, :total_pages)
    end
  end

  describe 'GET /api/v1/admin/users/:id' do
    it 'returns a user' do
      user = create(:user)

      get "/api/v1/admin/users/#{user.id}", headers: auth_headers(admin)

      expect(response).to have_http_status(:ok)
      expect(json_data[:id]).to eq(user.id)
      expect(json_data[:attributes]).to include(email: user.email, role: 'user')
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

    it 'rejects invalid role changes' do
      user = create(:user)

      patch "/api/v1/admin/users/#{user.id}",
            params:  { user: { role: 'owner' } },
            headers: auth_headers(admin)

      expect(response).to have_http_status(:unprocessable_content)
      expect(json_errors.first[:detail]).to eq('role is not included in the list')
      expect(user.reload).to be_user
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

  describe 'POST /api/v1/admin/users/:id/block' do
    it 'blocks a user' do
      user = create(:user)

      post "/api/v1/admin/users/#{user.id}/block", headers: auth_headers(admin)

      expect(response).to have_http_status(:ok)
      expect(user.reload).to be_blocked
    end

    it 'rejects blocking the last active admin' do
      post "/api/v1/admin/users/#{admin.id}/block", headers: auth_headers(admin)

      expect(response).to have_http_status(:unprocessable_content)
      expect(admin.reload).not_to be_blocked
    end
  end

  describe 'POST /api/v1/admin/users/:id/unblock' do
    it 'unblocks a user' do
      user = create(:user, :blocked)

      post "/api/v1/admin/users/#{user.id}/unblock", headers: auth_headers(admin)

      expect(response).to have_http_status(:ok)
      expect(user.reload).not_to be_blocked
    end
  end
end
