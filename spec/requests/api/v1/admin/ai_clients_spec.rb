# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Api::V1::Admin::AiClients', type: :request do
  let(:admin) { create(:user, :admin) }
  let(:regular_user) { create(:user) }

  describe 'GET /api/v1/admin/ai_clients' do
    it 'forbids non-admin users' do
      get '/api/v1/admin/ai_clients', headers: auth_headers(regular_user)

      expect(response).to have_http_status(:forbidden)
    end

    it 'lists clients' do
      create(:ai_client, name: 'Client')

      get '/api/v1/admin/ai_clients', headers: auth_headers(admin)

      expect(response).to have_http_status(:ok)
      expect(json_data.first[:attributes]).to include(name: 'Client')
    end
  end

  describe 'GET /api/v1/admin/ai_clients/:id' do
    it 'does not return raw API keys' do
      client = create(:ai_client, api_key: 'sk-secret-1234')

      get "/api/v1/admin/ai_clients/#{client.id}", headers: auth_headers(admin)

      expect(response).to have_http_status(:ok)
      attrs = json_data[:attributes]
      expect(attrs[:api_key_present]).to be(true)
      expect(attrs[:api_key_mask]).to eq('sk-...1234')
      expect(response.body).not_to include('sk-secret-1234')
    end
  end

  describe 'POST /api/v1/admin/ai_clients' do
    it 'creates a client' do
      post '/api/v1/admin/ai_clients',
           params:  { ai_client: { name: 'OpenAI', provider: 'openai', model: 'gpt-4.1-mini', api_key: 'sk-secret' } },
           headers: auth_headers(admin)

      expect(response).to have_http_status(:created)
      expect(AiClient.find(json_data[:id])).to have_attributes(name: 'OpenAI', provider: 'openai')
    end

    it 'requires an api key' do
      post '/api/v1/admin/ai_clients',
           params:  { ai_client: { name: 'OpenAI', provider: 'openai', model: 'gpt-4.1-mini' } },
           headers: auth_headers(admin)

      expect(response).to have_http_status(:unprocessable_content)
    end
  end

  describe 'PATCH /api/v1/admin/ai_clients/:id' do
    it 'preserves existing key when api_key is blank' do
      client = create(:ai_client, api_key: 'sk-original-1234')

      patch "/api/v1/admin/ai_clients/#{client.id}",
            params:  { ai_client: { name: 'Renamed', api_key: '' } },
            headers: auth_headers(admin)

      expect(response).to have_http_status(:ok)
      expect(client.reload.api_key).to eq('sk-original-1234')
      expect(client.name).to eq('Renamed')
    end

    it 'rejects disabling the active client' do
      client = create(:ai_client, enabled: true, active: true)

      patch "/api/v1/admin/ai_clients/#{client.id}",
            params:  { ai_client: { enabled: false } },
            headers: auth_headers(admin)

      expect(response).to have_http_status(:unprocessable_content)
    end
  end

  describe 'DELETE /api/v1/admin/ai_clients/:id' do
    it 'rejects deleting the active client' do
      client = create(:ai_client, active: true)

      delete "/api/v1/admin/ai_clients/#{client.id}", headers: auth_headers(admin)

      expect(response).to have_http_status(:unprocessable_content)
      expect(AiClient.exists?(client.id)).to be(true)
    end
  end

  describe 'POST /api/v1/admin/ai_clients/:id/activate' do
    it 'rejects activating disabled clients' do
      client = create(:ai_client, enabled: false, active: false)

      post "/api/v1/admin/ai_clients/#{client.id}/activate", headers: auth_headers(admin)

      expect(response).to have_http_status(:unprocessable_content)
    end

    it 'activates enabled clients' do
      client = create(:ai_client, enabled: true, active: false)

      post "/api/v1/admin/ai_clients/#{client.id}/activate", headers: auth_headers(admin)

      expect(response).to have_http_status(:ok)
      expect(client.reload).to be_active
    end
  end

  describe 'POST /api/v1/admin/ai_clients/:id/test' do
    it 'returns success' do
      client = create(:ai_client)
      dispatcher = instance_double(Ai::ProviderDispatcher, test: true)
      allow(Ai::ProviderDispatcher).to receive(:new).with(client).and_return(dispatcher)

      post "/api/v1/admin/ai_clients/#{client.id}/test", headers: auth_headers(admin)

      expect(response).to have_http_status(:ok)
      expect(json_meta).to include(ok: true)
    end

    it 'returns sanitized provider failures' do
      client = create(:ai_client)
      dispatcher = instance_double(Ai::ProviderDispatcher)
      allow(Ai::ProviderDispatcher).to receive(:new).with(client).and_return(dispatcher)
      allow(dispatcher).to receive(:test).and_raise(Ai::NonRetryableProviderError, 'openai status 401')

      post "/api/v1/admin/ai_clients/#{client.id}/test", headers: auth_headers(admin)

      expect(response).to have_http_status(:unprocessable_content)
      expect(json_errors.first[:detail]).to eq('openai status 401')
    end
  end
end
