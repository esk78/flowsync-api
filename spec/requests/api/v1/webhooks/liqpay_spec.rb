# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Api::V1::Webhooks::Liqpay', type: :request do
  let(:private_key) { 'private-test-key' }
  let(:payload) do
    {
      order_id:    'flowsync-1-test',
      status:      'success',
      description: 'FlowSync Pro plan'
    }
  end
  let(:data) { Base64.strict_encode64(payload.to_json) }
  let(:signature) { liqpay_signature(data) }

  before do
    allow(ENV).to receive(:fetch).and_call_original
    allow(ENV).to receive(:fetch).with('LIQPAY_PRIVATE_KEY').and_return(private_key)
  end

  describe 'POST /api/v1/webhooks/liqpay' do
    it 'accepts a valid signed payload and calls the webhook service' do
      allow(Subscriptions::ProcessLiqpayWebhookService).to receive(:call)

      post '/api/v1/webhooks/liqpay', params: { data:, signature: }

      expect(response).to have_http_status(:ok)
      expect(Subscriptions::ProcessLiqpayWebhookService).to have_received(:call).with(
        hash_including('order_id' => 'flowsync-1-test', 'status' => 'success')
      )
    end

    it 'rejects an invalid signature' do
      allow(Subscriptions::ProcessLiqpayWebhookService).to receive(:call)

      post '/api/v1/webhooks/liqpay', params: { data:, signature: 'invalid' }

      expect(response).to have_http_status(:forbidden)
      expect(Subscriptions::ProcessLiqpayWebhookService).not_to have_received(:call)
    end

    it 'does not require JWT authentication' do
      allow(Subscriptions::ProcessLiqpayWebhookService).to receive(:call)

      post '/api/v1/webhooks/liqpay', params: { data:, signature: }

      expect(response).not_to have_http_status(:unauthorized)
    end

    it 'returns 400 for malformed signed data' do
      malformed_data = Base64.strict_encode64('not-json')

      post '/api/v1/webhooks/liqpay',
           params: { data: malformed_data, signature: liqpay_signature(malformed_data) }

      expect(response).to have_http_status(:bad_request)
    end

    it 'returns 403 when data or signature is missing' do
      post '/api/v1/webhooks/liqpay', params: {}

      expect(response).to have_http_status(:forbidden)
    end
  end

  def liqpay_signature(data)
    Base64.strict_encode64(Digest::SHA1.digest("#{private_key}#{data}#{private_key}"))
  end
end
