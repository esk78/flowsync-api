# frozen_string_literal: true

require_dependency Rails.root.join('app/services/bank_accounts/currency_mapper').to_s
require_dependency Rails.root.join('app/services/bank_accounts/errors').to_s

module BankSync
  class MonobankService < BaseBankService
    API_URL = 'https://api.monobank.ua'.freeze

    def call
      client_info  = fetch_client_info
      account_data = find_account_data(client_info)
      account_currency = BankAccounts::CurrencyMapper.call(account_data['currencyCode'])

      import_statement(account_currency)
      update_balance(account_data['balance'].to_f / 100)
    rescue Faraday::Error => e
      Rails.logger.error "Monobank sync failed for account #{@account.id}: #{e.message}"
      raise
    end

    private

    def fetch_client_info
      client.get('/personal/client-info').body
    end

    def find_account_data(client_info)
      account_data = selectable_accounts(client_info).find { |account| account['id'] == @account.external_account_id }
      raise BankAccounts::AccountNotFoundError, 'Selected Monobank account was not found' if account_data.blank?

      account_data
    end

    def selectable_accounts(client_info)
      top_level = Array(client_info['accounts'])
      managed = Array(client_info['managedClients']).flat_map { |client| Array(client['accounts']) }

      top_level + managed
    end

    def import_statement(account_currency)
      from = (@account.synced_at || 30.days.ago).to_i
      to   = Time.current.to_i

      response = client.get("/personal/statement/#{@account.external_account_id}/#{from}/#{to}")
      Array(response.body).each { |item| upsert_transaction(map_transaction(item, account_currency)) }
    end

    # Map Monobank API response fields to our Transaction attributes
    def map_transaction(item, account_currency = @account.currency)
      amount = item['amount'].to_f / 100
      currency = item.key?('currencyCode') ? BankAccounts::CurrencyMapper.call(item['currencyCode']) : account_currency

      {
        external_id: item['id'],
        amount:,
        direction:   amount.negative? ? :expense : :income,
        description: item['description'],
        occurred_on: Time.at(item['time']).to_date,
        currency:,
        status:      :confirmed,
        raw_data:    item
      }
    end

    def client
      @client ||= build_client(
        url:     API_URL,
        headers: { 'X-Token' => @account.access_token }
      )
    end
  end
end
