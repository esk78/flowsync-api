# frozen_string_literal: true

module Ai
  class ProviderError < StandardError; end
  class RetryableProviderError < ProviderError; end
  class NonRetryableProviderError < ProviderError; end
end
