# frozen_string_literal: true

require_relative 'errors'

module BankAccounts
  class CurrencyMapper
    MAP = { 980 => 'UAH', 840 => 'USD', 978 => 'EUR' }.freeze

    def self.call(code)
      return code if MAP.value?(code)

      MAP.fetch(code.to_i) { raise UnsupportedCurrencyError, "Unsupported currency code #{code}" }
    end
  end
end
