# frozen_string_literal: true

require 'faraday'
require 'faraday/retry'
require_relative '../errors'

module Ai
  module Adapters
    class AnthropicAdapter
      BASE_URL = 'https://api.anthropic.com'

      def initialize(client, connection: nil)
        @client = client
        @connection = connection
      end

      def complete(prompt)
        Ai::ClientUrlValidator.new(BASE_URL).normalize

        response = connection.post('/v1/messages') do |request|
          request.headers['x-api-key'] = @client.api_key
          request.headers['anthropic-version'] = '2023-06-01'
          request.body = {
            model: @client.model,
            max_tokens: @client.max_tokens,
            temperature: @client.temperature.to_f,
            messages: [{ role: 'user', content: prompt }]
          }
        end

        handle_response(response)
      rescue Faraday::TimeoutError, Faraday::ConnectionFailed => e
        raise RetryableProviderError, "anthropic connection failed: #{e.class.name.demodulize}"
      end

      private

      def connection
        @connection ||= Faraday.new(url: BASE_URL) do |faraday|
          faraday.request :json
          faraday.response :json
          faraday.request :retry, max: 2, interval: 0.2, retry_statuses: [429, 500, 502, 503, 504]
          faraday.options.timeout = @client.timeout_seconds
          faraday.options.open_timeout = @client.timeout_seconds
        end
      end

      def handle_response(response)
        raise_error_for_status(response.status, 'anthropic')

        text = response.body.dig('content', 0, 'text')
        raise NonRetryableProviderError, 'anthropic response shape is invalid' if text.blank?

        text
      end

      def raise_error_for_status(status, provider)
        return if status.between?(200, 299)
        raise RetryableProviderError, "#{provider} status #{status}" if status == 429 || status >= 500

        raise NonRetryableProviderError, "#{provider} status #{status}"
      end
    end
  end
end
