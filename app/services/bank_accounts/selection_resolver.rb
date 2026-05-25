# frozen_string_literal: true

require_relative 'monobank_preview_service'
require_relative 'privatbank_preview_service'
require_relative 'errors'

module BankAccounts
  class SelectionResolver
    MANUAL_ACCOUNT_PATTERN = /\A(?:UA[0-9A-Z]{25,32}|[0-9]{8,34})\z/

    def initialize(bank_slug:, access_token:, external_account_id: nil, external_account_iban: nil)
      @bank_slug = bank_slug
      @access_token = access_token
      @external_account_id = external_account_id
      @external_account_iban = external_account_iban
    end

    def call
      case bank_slug
      when 'monobank'
        resolve_monobank
      when 'privatbank'
        resolve_privatbank
      else
        raise AccountNotFoundError, "Unsupported bank #{bank_slug}"
      end
    end

    private

    attr_reader :bank_slug, :access_token, :external_account_id, :external_account_iban

    def resolve_monobank
      selected = MonobankPreviewService.new(access_token:).call[:data].find do |account|
        account[:id] == external_account_id
      end

      raise AccountNotFoundError, 'Selected Monobank account was not found' if selected.blank?

      {
        external_account_id: selected[:id],
        external_account_label: selected[:label],
        external_account_mask: selected[:mask],
        external_account_iban: selected[:iban],
        external_account_owner: selected[:owner],
        currency: selected[:currency]
      }
    end

    def resolve_privatbank
      normalized = normalize_manual_account(external_account_iban.presence || external_account_id)

      {
        external_account_id: normalized,
        external_account_iban: normalized,
        external_account_label: "PrivatBank #{short_account(normalized)}",
        external_account_mask: short_account(normalized),
        external_account_owner: nil
      }
    end

    def normalize_manual_account(value)
      normalized = value.to_s.upcase.gsub(/\s+/, '')
      raise ManualAccountInvalidError, 'PrivatBank account number is invalid' unless normalized.match?(MANUAL_ACCOUNT_PATTERN)

      normalized
    end

    def short_account(value)
      return value if value.length <= 8

      "••••#{value.last(4)}"
    end
  end
end
