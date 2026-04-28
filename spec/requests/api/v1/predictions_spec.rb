# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Api::V1::Predictions', type: :request do
  let(:user)    { create(:user, :starter) }
  let(:headers) { auth_headers(user) }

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
  end
end
