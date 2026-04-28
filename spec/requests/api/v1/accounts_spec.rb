# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Api::V1::Accounts', type: :request do
  let(:user)    { create(:user) }
  let(:headers) { auth_headers(user) }

  describe 'GET /api/v1/accounts' do
    let!(:own_accounts)   { create_list(:account, 2, user:) }
    let!(:other_account) { create(:account) } # belongs to another user

    it 'returns only current user accounts' do
      get '/api/v1/accounts', headers: headers

      expect(response).to have_http_status(:ok)
      expect(json_data.size).to eq(2)
    end

    it 'returns 401 without auth token' do
      get '/api/v1/accounts'
      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe 'POST /api/v1/accounts' do
    let(:valid_params) do
      {
        account: {
          name:         'Monobank black',
          bank_slug:    'monobank',
          currency:     'UAH',
          access_token: 'u0xtest'
        }
      }
    end

    it 'creates account and enqueues sync job' do
      expect {
        post '/api/v1/accounts', params: valid_params, headers: headers
      }.to have_enqueued_job(BankSyncJob)

      expect(response).to have_http_status(:created)
      expect(json_meta[:sync_queued]).to be(true)
    end

    it 'returns 422 with missing required fields' do
      post '/api/v1/accounts', params: { account: { name: '' } }, headers: headers
      expect(response).to have_http_status(:unprocessable_content)
    end
  end

  describe 'POST /api/v1/accounts/:id/sync' do
    let(:account) { create(:account, user:) }

    it 'enqueues sync job and returns 202' do
      expect {
        post "/api/v1/accounts/#{account.id}/sync", headers: headers
      }.to have_enqueued_job(BankSyncJob).with(account.id)

      expect(response).to have_http_status(:accepted)
    end

    it 'returns 403 for another user account' do
      other_account = create(:account)
      post "/api/v1/accounts/#{other_account.id}/sync", headers: headers
      expect(response).to have_http_status(:not_found)
    end
  end
end
