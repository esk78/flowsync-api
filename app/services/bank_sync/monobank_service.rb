# frozen_string_literal: true

module BankSync
  class MonobankService < BaseBankService
    API_URL = 'https://api.monobank.ua'.freeze

    def call
      client_info  = fetch_client_info
      account_data = find_account_data(client_info)

      import_statement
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
      # Use the first UAH account if no specific account is matched
      accounts = client_info['accounts'] || []
      accounts.find { |a| a['currencyCode'] == 980 } || accounts.first || {}
    end

    def import_statement
      from = (@account.synced_at || 30.days.ago).to_i
      to   = Time.current.to_i

      response = client.get("/personal/statement/0/#{from}/#{to}")
      Array(response.body).each { |item| upsert_transaction(map_transaction(item)) }
    end

    # Map Monobank API response fields to our Transaction attributes
    def map_transaction(item)
      amount = item['amount'].to_f / 100
      {
        external_id: item['id'],
        amount:,
        direction:   amount.negative? ? :expense : :income,
        description: item['description'],
        occurred_on: Time.at(item['time']).to_date,
        currency:    :UAH,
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
