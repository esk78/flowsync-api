# frozen_string_literal: true

require_relative 'errors'

module Ai
  class ProviderDispatcher
    def initialize(client = AiClient.active_enabled)
      @client = client
    end

    def complete(prompt)
      raise NonRetryableProviderError, 'missing active AI client' unless @client

      adapter.complete(prompt)
    end

    def test
      complete('Return {"ok":true} as JSON.')
      true
    end

    private

    def adapter
      case @client.provider
      when 'anthropic' then Adapters::AnthropicAdapter.new(@client)
      when 'openai' then Adapters::OpenaiAdapter.new(@client)
      when 'openai_compatible' then Adapters::OpenaiCompatibleAdapter.new(@client)
      else raise NonRetryableProviderError, 'unsupported AI provider'
      end
    end
  end
end
