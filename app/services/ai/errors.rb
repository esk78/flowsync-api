# frozen_string_literal: true

module Ai
  module Errors; end

  class ProviderError < StandardError; end
  class RetryableProviderError < ProviderError; end
  class NonRetryableProviderError < ProviderError; end
end
