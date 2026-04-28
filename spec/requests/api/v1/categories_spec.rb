# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Api::V1::Categories', type: :request do
  let(:user)    { create(:user, :without_callbacks) }
  let(:headers) { auth_headers(user) }

  describe 'GET /api/v1/categories' do
    let!(:system_cats) { create_list(:category, 3, :system) }
    let!(:own_cats)    { create_list(:category, 2, user:) }
    let!(:other_cat)   { create(:category) } # another user

    it 'returns own + system categories, excludes others' do
      get '/api/v1/categories', headers: headers
      expect(response).to have_http_status(:ok)
      expect(json_data.size).to eq(5)
    end

    it 'filters by kind' do
      create(:category, :income, user:)
      get '/api/v1/categories', params: { kind: 'income' }, headers: headers
      expect(json_data.all? { |c| c.dig(:attributes, :kind) == 'income' }).to be true
    end
  end

  describe 'DELETE /api/v1/categories/:id' do
    it 'deletes a custom category' do
      category = create(:category, user:)
      delete "/api/v1/categories/#{category.id}", headers: headers
      expect(response).to have_http_status(:no_content)
    end

    it 'forbids deleting a system category' do
      system_cat = create(:category, :system)
      delete "/api/v1/categories/#{system_cat.id}", headers: headers
      expect(response).to have_http_status(:forbidden)
    end

    it 'nullifies transactions on category delete' do
      category    = create(:category, user:)
      account     = create(:account, user:)
      transaction = create(:transaction, account:, category:)

      delete "/api/v1/categories/#{category.id}", headers: headers
      expect(transaction.reload.category_id).to be_nil
    end
  end
end
