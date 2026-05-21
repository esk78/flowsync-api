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

  describe 'GET /api/v1/accounts/:id' do
    let(:account) { create(:account, user:) }

    it 'returns the current user account without sensitive access token' do
      get "/api/v1/accounts/#{account.id}", headers: headers

      expect(response).to have_http_status(:ok)
      expect(json_data.dig(:attributes, :name)).to eq(account.name)
      expect(json_data.dig(:attributes)).not_to have_key(:access_token)
    end

    it 'returns 404 for another user account' do
      other_account = create(:account)

      get "/api/v1/accounts/#{other_account.id}", headers: headers

      expect(response).to have_http_status(:not_found)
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
      expect(json_data.dig(:attributes)).not_to have_key(:access_token)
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

  describe 'PATCH /api/v1/accounts/:id' do
    let(:account) { create(:account, :monobank, user:, access_token: 'original-token') }

    it 'updates name only' do
      patch "/api/v1/accounts/#{account.id}",
            params:  {
              account: {
                name:         'Updated card',
                bank_slug:    'privatbank',
                access_token: 'changed-token'
              }
            },
            headers: headers

      expect(response).to have_http_status(:ok)
      expect(account.reload).to have_attributes(
        name:         'Updated card',
        bank_slug:    'monobank',
        access_token: 'original-token'
      )
      expect(json_data.dig(:attributes)).not_to have_key(:access_token)
    end

    it 'returns 404 for another user account' do
      other_account = create(:account)

      patch "/api/v1/accounts/#{other_account.id}",
            params:  { account: { name: 'Blocked' } },
            headers: headers

      expect(response).to have_http_status(:not_found)
    end
  end

  describe 'DELETE /api/v1/accounts/:id' do
    let(:account) { create(:account, user:) }

    it 'destroys the current user account and dependent transactions' do
      transaction = create(:transaction, account:)

      delete "/api/v1/accounts/#{account.id}", headers: headers

      expect(response).to have_http_status(:no_content)
      expect(Account.exists?(account.id)).to be(false)
      expect(Transaction.exists?(transaction.id)).to be(false)
    end

    it 'returns 404 for another user account' do
      other_account = create(:account)

      delete "/api/v1/accounts/#{other_account.id}", headers: headers

      expect(response).to have_http_status(:not_found)
      expect(other_account.reload).to be_persisted
    end
  end
end
