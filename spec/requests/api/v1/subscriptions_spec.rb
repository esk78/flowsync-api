# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Api::V1::Subscriptions', type: :request do
  let(:user)    { create(:user) }
  let(:headers) { auth_headers(user) }

  describe 'GET /api/v1/subscription' do
    it 'returns the current subscription with features' do
      get '/api/v1/subscription', headers: headers

      expect(response).to have_http_status(:ok)
      expect(json_data.dig(:attributes, :plan)).to eq('free')
      expect(json_data.dig(:attributes, :features)).to include(
                                                             max_accounts: 1,
                                                             predictions:  false
                                                           )
    end
  end

  describe 'POST /api/v1/subscription/upgrade' do
    it 'returns a LiqPay payment URL' do
      post '/api/v1/subscription/upgrade',
           params:  { plan: 'starter' },
           headers: headers

      expect(response).to have_http_status(:ok)
      expect(json_meta[:payment_url]).to include('liqpay.ua')
      expect(json_meta[:order_id]).to be_present
    end

    it 'returns the existing 422 error contract for invalid plan name' do
      post '/api/v1/subscription/upgrade',
           params:  { plan: 'enterprise' },
           headers: headers

      expect(response).to have_http_status(:unprocessable_content)
      expect(json_errors).to contain_exactly(
                                status: '422',
                                title:  'unprocessable_entity',
                                detail: "'enterprise' is not a valid paid plan"
                              )
    end
  end

  describe 'POST /api/v1/subscription/cancel' do
    let(:user) { create(:user, :pro) }

    it 'sets cancel_at_period_end to true' do
      post '/api/v1/subscription/cancel', headers: headers

      expect(response).to have_http_status(:ok)
      expect(json_data.dig(:attributes, :cancel_at_period_end)).to be(true)
    end

    it 'returns 403 when user is on free plan' do
      free_user = create(:user)
      post '/api/v1/subscription/cancel', headers: auth_headers(free_user)
      expect(response).to have_http_status(:forbidden)
    end
  end
end
