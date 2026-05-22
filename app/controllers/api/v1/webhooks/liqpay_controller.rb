# frozen_string_literal: true

module Api
  module V1
    module Webhooks
      class LiqpayController < ApplicationController
        # LiqPay sends raw POST without a JWT — skip Devise auth entirely
        skip_before_action :authenticate_user!, raise: false

        before_action :verify_liqpay_signature!

        # POST /api/v1/webhooks/liqpay
        def receive
          Subscriptions::ProcessLiqpayWebhookService.call(decoded_data)
          head :ok
        rescue JSON::ParserError, ArgumentError
          render_error('bad_request', 'Invalid LiqPay payload', :bad_request)
        end

        private

        # LiqPay signature: SHA1(private_key + data + private_key) encoded in Base64
        def verify_liqpay_signature!
          expected = Base64.strict_encode64(
            Digest::SHA1.digest("#{liqpay_private_key}#{params[:data]}#{liqpay_private_key}")
          )

          unless ActiveSupport::SecurityUtils.secure_compare(expected, params[:signature].to_s)
            render_error('forbidden', 'Invalid LiqPay signature', :forbidden)
          end
        end

        def decoded_data
          raise ArgumentError if params[:data].blank?

          JSON.parse(Base64.strict_decode64(params[:data]))
        end

        def liqpay_private_key
          ENV.fetch('LIQPAY_PRIVATE_KEY')
        end
      end
    end
  end
end
