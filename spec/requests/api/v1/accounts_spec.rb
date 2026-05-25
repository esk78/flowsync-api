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
          name:                'PrivatBank main',
          bank_slug:           'privatbank',
          currency:            'UAH',
          access_token:        'u0xtest',
          external_account_id: 'UA123456789012345678901234567'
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

    it 'delays initial Monobank sync to avoid client-info rate limits after create revalidation' do
      preview = instance_double(
        BankAccounts::MonobankPreviewService,
        call: {
          data: [
            {
              id: 'mono-a',
              label: 'black • 5375••••1234',
              mask: '5375••••1234',
              iban: 'UA733220010000026201234567890',
              owner: nil,
              currency: 'UAH'
            }
          ],
          meta: { manual_entry_required: false }
        }
      )
      allow(BankAccounts::MonobankPreviewService).to receive(:new).and_return(preview)

      expect {
        post '/api/v1/accounts',
             params:  {
               account: {
                 name: 'Mono black',
                 bank_slug: 'monobank',
                 currency: 'USD',
                 access_token: 'u0xtest',
                 external_account_id: 'mono-a',
                 external_account_label: 'forged label',
                 external_account_mask: 'forged mask',
                 external_account_owner: 'forged owner'
               }
             },
             headers: headers
      }.to have_enqueued_job(BankSyncJob)

      expect(response).to have_http_status(:created)
      expect(ActiveJob::Base.queue_adapter.enqueued_jobs.last[:at]).to be > 60.seconds.from_now.to_f
      account = Account.find(json_data[:id])
      expect(account).to have_attributes(
        external_account_label: 'black • 5375••••1234',
        external_account_mask: '5375••••1234',
        external_account_owner: nil,
        external_account_iban: 'UA733220010000026201234567890',
        currency: 'UAH'
      )
    end

    it 'rejects duplicate external account connections' do
      create(:account, :privatbank, user:, external_account_id: 'UA123456789012345678901234567')

      post '/api/v1/accounts', params: valid_params, headers: headers

      expect(response).to have_http_status(:unprocessable_content)
      expect(json_errors.first[:detail]).to include('external_account_id is already connected')
    end

    it 'returns 422 with missing required fields' do
      post '/api/v1/accounts', params: { account: { name: '' } }, headers: headers
      expect(response).to have_http_status(:unprocessable_content)
    end
  end

  describe 'POST /api/v1/accounts/preview' do
    it 'requires authentication' do
      post '/api/v1/accounts/preview',
           params: { account: { bank_slug: 'monobank', access_token: 'token' } }

      expect(response).to have_http_status(:unauthorized)
    end

    it 'rejects blocked users' do
      blocked_user = create(:user, :blocked)

      post '/api/v1/accounts/preview',
           params:  { account: { bank_slug: 'monobank', access_token: 'token' } },
           headers: auth_headers(blocked_user)

      expect(response).to have_http_status(:forbidden)
    end

    it 'returns normalized Monobank preview data without token' do
      preview = instance_double(
        BankAccounts::MonobankPreviewService,
        call: {
          data: [
            {
              id: 'mono-a',
              bank_slug: 'monobank',
              label: 'black • 5375••••1234',
              currency: 'UAH',
              balance: 1234.56,
              iban: 'UA733220010000026201234567890',
              mask: '5375••••1234',
              owner: nil,
              source: 'account'
            }
          ],
          meta: { manual_entry_required: false }
        }
      )
      allow(BankAccounts::MonobankPreviewService).to receive(:new)
        .with(access_token: 'secret-token')
        .and_return(preview)

      post '/api/v1/accounts/preview',
           params:  { account: { bank_slug: 'monobank', access_token: 'secret-token' } },
           headers: headers

      expect(response).to have_http_status(:ok)
      expect(json_data.first[:id]).to eq('mono-a')
      expect(json_meta[:manual_entry_required]).to be(false)
      expect(response.body).not_to include('secret-token')
    end

    it 'returns PrivatBank manual fallback' do
      post '/api/v1/accounts/preview',
           params:  { account: { bank_slug: 'privatbank', access_token: 'secret-token' } },
           headers: headers

      expect(response).to have_http_status(:ok)
      expect(json_data).to eq([])
      expect(json_meta[:manual_entry_required]).to be(true)
    end

    it 'maps invalid bank token errors' do
      preview = instance_double(BankAccounts::MonobankPreviewService)
      allow(preview).to receive(:call).and_raise(BankAccounts::InvalidTokenError)
      allow(BankAccounts::MonobankPreviewService).to receive(:new).and_return(preview)

      post '/api/v1/accounts/preview',
           params:  { account: { bank_slug: 'monobank', access_token: 'bad-token' } },
           headers: headers

      expect(response).to have_http_status(:unprocessable_content)
      expect(json_errors.first[:title]).to eq('invalid_token')
    end

    it 'maps Monobank rate limit errors' do
      preview = instance_double(BankAccounts::MonobankPreviewService)
      allow(preview).to receive(:call).and_raise(BankAccounts::RateLimitedError)
      allow(BankAccounts::MonobankPreviewService).to receive(:new).and_return(preview)

      post '/api/v1/accounts/preview',
           params:  { account: { bank_slug: 'monobank', access_token: 'rate-token' } },
           headers: headers

      expect(response).to have_http_status(:too_many_requests)
      expect(json_errors.first[:title]).to eq('rate_limited')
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
