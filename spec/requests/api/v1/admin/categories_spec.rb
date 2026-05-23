# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Api::V1::Admin::Categories', type: :request do
  let(:admin) { create(:user, :admin) }
  let(:regular_user) { create(:user) }

  describe 'GET /api/v1/admin/categories' do
    it 'forbids non-admin users' do
      get '/api/v1/admin/categories', headers: auth_headers(regular_user)

      expect(response).to have_http_status(:forbidden)
    end

    it 'returns system templates ordered by kind and name' do
      income = create(:category, :system, name: 'Salary', slug: 'salary', kind: :income)
      expense = create(:category, :system, name: 'Food', slug: 'food', kind: :expense)
      create(:category, name: 'Custom', slug: 'custom')

      get '/api/v1/admin/categories', headers: auth_headers(admin)

      expect(response).to have_http_status(:ok)
      expect(json_data.pluck(:id)).to eq([expense.id, income.id])
    end
  end

  describe 'POST /api/v1/admin/categories' do
    it 'creates a template' do
      post '/api/v1/admin/categories',
           params:  { category: { name: 'Salary', slug: 'salary', icon: 'wallet', color: '#00AA00', kind: 'income' } },
           headers: auth_headers(admin)

      expect(response).to have_http_status(:created)
      expect(Category.find(json_data[:id])).to have_attributes(user_id: nil, is_system: true, slug: 'salary')
    end
  end

  describe 'PATCH /api/v1/admin/categories/:id' do
    it 'updates a template' do
      template = create(:category, :system, slug: 'old-name')

      patch "/api/v1/admin/categories/#{template.id}",
            params:  { category: { name: 'New Name', slug: 'new-name' } },
            headers: auth_headers(admin)

      expect(response).to have_http_status(:ok)
      expect(template.reload).to have_attributes(name: 'New Name', slug: 'new-name')
    end
  end

  describe 'DELETE /api/v1/admin/categories/:id' do
    it 'deletes a template without synced user copies' do
      admin
      template = create(:category, :system, slug: 'unused')

      delete "/api/v1/admin/categories/#{template.id}", headers: auth_headers(admin)

      expect(response).to have_http_status(:no_content)
      expect(Category.exists?(template.id)).to be(false)
    end

    it 'rejects deleting a template that has synced user copies' do
      template = create(:category, user: nil, is_system: true, slug: 'salary')
      user = create(:user, :without_callbacks)
      create(:category, user:, is_system: true, slug: 'salary')

      delete "/api/v1/admin/categories/#{template.id}", headers: auth_headers(admin)

      expect(response).to have_http_status(:unprocessable_content)
      expect(Category.exists?(template.id)).to be(true)
    end
  end

  describe 'POST /api/v1/admin/categories/sync' do
    it 'syncs templates to users' do
      create(:category, :system, name: 'Salary', slug: 'salary')
      create(:user)

      post '/api/v1/admin/categories/sync', headers: auth_headers(admin)

      expect(response).to have_http_status(:ok)
      expect(json_meta).to include(:created, :updated)
    end
  end
end
