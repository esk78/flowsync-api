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

  describe 'GET /api/v1/categories/:id' do
    it 'shows a system category' do
      system_cat = create(:category, :system)

      get "/api/v1/categories/#{system_cat.id}", headers: headers

      expect(response).to have_http_status(:ok)
      expect(json_data[:id]).to eq(system_cat.id.to_s)
    end

    it 'shows the current user category' do
      category = create(:category, user:)

      get "/api/v1/categories/#{category.id}", headers: headers

      expect(response).to have_http_status(:ok)
      expect(json_data[:id]).to eq(category.id.to_s)
    end

    it 'returns 404 for another user category' do
      other_category = create(:category)

      get "/api/v1/categories/#{other_category.id}", headers: headers

      expect(response).to have_http_status(:not_found)
    end
  end

  describe 'POST /api/v1/categories' do
    it 'creates a custom category' do
      post '/api/v1/categories',
           params:  { category: { name: 'Groceries', icon: 'G', color: '#22AA33', kind: 'expense' } },
           headers: headers

      expect(response).to have_http_status(:created)
      expect(json_data.dig(:attributes, :name)).to eq('Groceries')
      expect(Category.find(json_data[:id]).user).to eq(user)
    end

    it 'returns validation errors for duplicate names' do
      create(:category, user:, name: 'Groceries')

      post '/api/v1/categories',
           params:  { category: { name: 'groceries', color: '#22AA33', kind: 'expense' } },
           headers: headers

      expect(response).to have_http_status(:unprocessable_content)
    end

    it 'returns validation errors for invalid color' do
      post '/api/v1/categories',
           params:  { category: { name: 'Bad color', color: 'green', kind: 'expense' } },
           headers: headers

      expect(response).to have_http_status(:unprocessable_content)
    end
  end

  describe 'PATCH /api/v1/categories/:id' do
    it 'updates the current user category' do
      category = create(:category, user:)

      patch "/api/v1/categories/#{category.id}",
            params:  { category: { name: 'Updated', color: '#111111' } },
            headers: headers

      expect(response).to have_http_status(:ok)
      expect(category.reload).to have_attributes(name: 'Updated', color: '#111111')
    end

    it 'forbids updating a system category' do
      system_cat = create(:category, :system)

      patch "/api/v1/categories/#{system_cat.id}",
            params:  { category: { name: 'Changed' } },
            headers: headers

      expect(response).to have_http_status(:forbidden)
    end

    it 'returns 404 for another user category' do
      other_category = create(:category)

      patch "/api/v1/categories/#{other_category.id}",
            params:  { category: { name: 'Changed' } },
            headers: headers

      expect(response).to have_http_status(:not_found)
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
