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
