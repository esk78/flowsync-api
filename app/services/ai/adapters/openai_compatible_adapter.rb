# frozen_string_literal: true

require 'faraday'
require 'faraday/retry'
require_relative '../errors'

module Ai
  module Adapters
    class OpenaiCompatibleAdapter
      def initialize(client, connection: nil)
        @client = client
        @connection = connection
      end

      def complete(prompt)
        Ai::ClientUrlValidator.new(@client.base_url).normalize

        response = connection.post('/chat/completions') do |request|
          request.headers['Authorization'] = "Bearer #{@client.api_key}"
          request.body = payload(prompt)
        end

        handle_response(response)
      rescue Faraday::TimeoutError, Faraday::ConnectionFailed => e
        raise RetryableProviderError, "openai_compatible connection failed: #{e.class.name.demodulize}"
      end

      private

      def connection
        @connection ||= Faraday.new(url: @client.base_url) do |faraday|
          faraday.request :json
          faraday.response :json
          faraday.request :retry, max: 2, interval: 0.2, retry_statuses: [429, 500, 502, 503, 504]
          faraday.options.timeout = @client.timeout_seconds
          faraday.options.open_timeout = @client.timeout_seconds
        end
      end

      def payload(prompt)
        {
          model: @client.model,
          max_tokens: @client.max_tokens,
          temperature: @client.temperature.to_f,
          messages: [{ role: 'user', content: prompt }]
        }
      end

      def handle_response(response)
        raise_error_for_status(response.status)

        text = response.body.dig('choices', 0, 'message', 'content')
        raise NonRetryableProviderError, 'openai_compatible response shape is invalid' if text.blank?

        text
      end

      def raise_error_for_status(status)
        return if status.between?(200, 299)
        raise RetryableProviderError, "openai_compatible status #{status}" if status == 429 || status >= 500

        raise NonRetryableProviderError, "openai_compatible status #{status}"
      end
    end
  end
end
