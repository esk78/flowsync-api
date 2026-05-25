# frozen_string_literal: true

module BankAccounts
  module Errors; end

  class Error < StandardError; end
  class InvalidTokenError < Error; end
  class RateLimitedError < Error; end
  class UnsupportedCurrencyError < Error; end
  class AccountNotFoundError < Error; end
  class ManualAccountInvalidError < Error; end
  class AccountFilterUnsupportedError < Error; end
end
