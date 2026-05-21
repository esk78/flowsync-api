# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Api::V1::Predictions', type: :request do
  let(:user)    { create(:user, :starter) }
  let(:headers) { auth_headers(user) }

  describe 'GET /api/v1/predictions' do
    let!(:own_predictions) { create_list(:prediction, 2, user:) }
    let!(:other_prediction) { create(:prediction) }

    it 'returns only current user predictions with pagination meta' do
      get '/api/v1/predictions', headers: headers

      expect(response).to have_http_status(:ok)
      expect(json_data.size).to eq(2)
      expect(json_data.pluck(:id)).not_to include(other_prediction.id.to_s)
      expect(json_meta).to include(:total, :page, :per_page, :total_pages)
    end

    it 'requires a paid prediction plan' do
      free_user = create(:user)

      get '/api/v1/predictions', headers: auth_headers(free_user)

      expect(response).to have_http_status(:payment_required)
    end
  end

  describe 'GET /api/v1/predictions/:id' do
    it 'returns the current user prediction with risk_percent' do
      prediction = create(:prediction, user:, risk_score: 0.37)

      get "/api/v1/predictions/#{prediction.id}", headers: headers

      expect(response).to have_http_status(:ok)
      expect(json_data[:id]).to eq(prediction.id.to_s)
      expect(json_data.dig(:attributes, :risk_percent)).to eq(37)
    end

    it 'returns 404 for another user prediction' do
      other_prediction = create(:prediction)

      get "/api/v1/predictions/#{other_prediction.id}", headers: headers

      expect(response).to have_http_status(:not_found)
    end

    it 'requires a paid prediction plan' do
      prediction = create(:prediction, user:)
      free_user = create(:user)

      get "/api/v1/predictions/#{prediction.id}", headers: auth_headers(free_user)

      expect(response).to have_http_status(:payment_required)
    end
  end

  describe 'GET /api/v1/predictions/latest' do
    context 'when prediction exists' do
      let!(:prediction) { create(:prediction, user:, status: :high_risk) }

      it 'returns the latest prediction' do
        get '/api/v1/predictions/latest', headers: headers
        expect(response).to have_http_status(:ok)
        expect(json_data.dig(:attributes, :status)).to eq('high_risk')
      end
    end

    context 'when no predictions yet' do
      it 'returns nil data with a message' do
        get '/api/v1/predictions/latest', headers: headers
        expect(response).to have_http_status(:ok)
        expect(json_body[:data]).to be_nil
        expect(json_meta[:message]).to be_present
      end
    end

    context 'when user is on free plan' do
      let(:user) { create(:user) } # free plan by default

      it 'returns 402 Payment Required' do
        get '/api/v1/predictions/latest', headers: headers
        expect(response).to have_http_status(:payment_required)
      end
    end
  end

  describe 'POST /api/v1/predictions/generate' do
    it 'enqueues AiPredictJob and returns 202' do
      expect {
        post '/api/v1/predictions/generate', headers: headers
      }.to have_enqueued_job(AiPredictJob).with(user.id)

      expect(response).to have_http_status(:accepted)
      expect(json_meta[:status]).to eq('queued')
    end

    it 'requires a paid prediction plan' do
      free_user = create(:user)

      post '/api/v1/predictions/generate', headers: auth_headers(free_user)

      expect(response).to have_http_status(:payment_required)
    end
  end
end
