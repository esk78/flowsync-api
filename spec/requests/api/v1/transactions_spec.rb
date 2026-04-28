# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Api::V1::Transactions', type: :request do
  let(:user)    { create(:user) }
  let(:account) { create(:account, :monobank, user:) }
  let(:headers) { auth_headers(user) }

  describe 'GET /api/v1/transactions' do
    let!(:expenses) { create_list(:transaction, 3, account:) }
    let!(:income)   { create(:transaction, :income, account:) }
    let!(:other)    { create(:transaction) } # different user

    it 'returns only current user transactions' do
      get '/api/v1/transactions', headers: headers
      expect(response).to have_http_status(:ok)
      expect(json_data.size).to eq(4)
    end

    it 'filters by direction' do
      get '/api/v1/transactions', params: { direction: 'income' }, headers: headers
      expect(json_data.size).to eq(1)
    end

    it 'filters by account_id' do
      other_account = create(:account, :privatbank, user:)
      create(:transaction, account: other_account)

      get '/api/v1/transactions', params: { account_id: account.id }, headers: headers
      expect(json_data.size).to eq(4)
    end

    it 'filters by date range' do
      create(:transaction, account:, occurred_on: 60.days.ago)

      get '/api/v1/transactions',
          params: { date_from: 31.days.ago.to_date, date_to: Date.current },
          headers: headers

      expect(json_data.size).to eq(4)
    end

    it 'includes pagination meta' do
      get '/api/v1/transactions', headers: headers
      expect(json_meta).to include(:total, :page, :per_page, :total_pages)
    end
  end

  describe 'PATCH /api/v1/transactions/:id' do
    let(:transaction) { create(:transaction, account:) }
    let(:category)    { create(:category, user:) }

    it 'updates category and description' do
      patch "/api/v1/transactions/#{transaction.id}",
            params:  { transaction: { category_id: category.id, description: 'Office lunch' } },
            headers: headers

      expect(response).to have_http_status(:ok)
      expect(transaction.reload.category_id).to eq(category.id)
    end

    it 'does not allow updating amount' do
      original_amount = transaction.amount

      patch "/api/v1/transactions/#{transaction.id}",
            params:  { transaction: { amount: 999 } },
            headers: headers

      expect(transaction.reload.amount).to eq(original_amount)
    end

    it 'returns 404 for another user transaction' do
      other_txn = create(:transaction)
      patch "/api/v1/transactions/#{other_txn.id}", params: {}, headers: headers
      expect(response).to have_http_status(:not_found)
    end
  end
end
