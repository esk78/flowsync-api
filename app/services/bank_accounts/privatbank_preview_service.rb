# frozen_string_literal: true

module BankAccounts
  class PrivatbankPreviewService
    def initialize(access_token:)
      @access_token = access_token
    end

    def call
      { data: [], meta: { manual_entry_required: true } }
    end
  end
end
