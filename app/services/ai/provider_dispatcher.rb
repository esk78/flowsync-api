# frozen_string_literal: true

require_relative 'errors'

module Ai
  class ProviderDispatcher
    def initialize(client = AiClient.active_enabled)
      @client = client
    end

    def complete(_prompt)
      raise NonRetryableProviderError, 'missing active AI client' unless @client

      raise NonRetryableProviderError, 'AI provider adapters are not configured'
    end

    def test
      complete('Return {"ok":true} as JSON.')
      true
    end
  end
end
