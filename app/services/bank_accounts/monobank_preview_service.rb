# frozen_string_literal: true

require_relative 'currency_mapper'
require_relative 'errors'

module BankAccounts
  class MonobankPreviewService
    API_URL = 'https://api.monobank.ua'

    def initialize(access_token:, client: nil)
      @access_token = access_token
      @client = client
    end

    def call
      { data: normalized_accounts, meta: { manual_entry_required: false } }
    rescue Faraday::UnauthorizedError, Faraday::ForbiddenError
      raise InvalidTokenError, 'Monobank token is invalid or lacks account access'
    rescue Faraday::TooManyRequestsError
      raise RateLimitedError, 'Monobank allows client-info once per 60 seconds'
    end

    private

    attr_reader :access_token

    def normalized_accounts
      selectable_accounts.filter_map do |account, owner, source|
        next if account['id'].blank?

        normalize_account(account, owner, source)
      end
    end

    def selectable_accounts
      top_level = Array(client_info['accounts']).map { |account| [account, nil, 'account'] }
      managed = Array(client_info['managedClients']).flat_map do |managed_client|
        owner = managed_client['name'] || managed_client['clientId']
        Array(managed_client['accounts']).map { |account| [account, owner, 'managed_client_account'] }
      end

      top_level + managed
    end

    def normalize_account(account, owner, source)
      mask = first_mask(account['maskedPan'])

      {
        id: account.fetch('id'),
        bank_slug: 'monobank',
        label: [owner, account['type'], mask].compact_blank.join(' • '),
        currency: CurrencyMapper.call(account['currencyCode']),
        balance: account['balance'].to_f / 100,
        iban: account['iban'],
        mask:,
        owner:,
        source:
      }
    end

    def first_mask(value)
      Array(value).first
    end

    def client_info
      @client_info ||= client.get('/personal/client-info').body
    end

    def client
      @client ||= Faraday.new(url: API_URL) do |f|
        f.headers['X-Token'] = access_token
        f.request :retry, max: 2, interval: 0.5
        f.response :json
        f.response :raise_error
      end
    end
  end
end
