# frozen_string_literal: true

require_dependency Rails.root.join('app/services/bank_accounts/errors').to_s

module BankSync
  class PrivatbankService < BaseBankService
    API_URL = 'https://acp.privatbank.ua/api'.freeze

    def call
      import_transactions
      update_account_balance
    rescue Faraday::Error => e
      Rails.logger.error "PrivatBank sync failed for account #{@account.id}: #{e.message}"
      raise
    end

    private

    def import_transactions
      date_from = (@account.synced_at || 30.days.ago).strftime('%d-%m-%Y')
      date_to   = Date.current.strftime('%d-%m-%Y')

      response = client.get(
        '/statements/transactions',
        acc:       account_filter,
        startDate: date_from,
        endDate:   date_to,
        limit:     100
      )
      ensure_account_filter_supported!(response.body)

      transactions = response.body.dig('StatementsResponse', 'statements') || []
      transactions.each { |item| upsert_transaction(map_transaction(item)) }
    end

    def update_account_balance
      response = client.get('/statements/balance', acc: account_filter)
      ensure_account_filter_supported!(response.body)

      balance  = response.body.dig('StatementsResponse', 'balance').to_f
      update_balance(balance)
    end

    def account_filter
      @account_filter ||= begin
        value = @account.external_account_iban.presence || @account.external_account_id.presence
        raise BankAccounts::AccountNotFoundError, 'PrivatBank account filter is required' if value.blank?

        value
      end
    end

    def ensure_account_filter_supported!(body)
      message = [body['error'], body['Error'], body.dig('StatementsResponse', 'error')].compact.join(' ')
      return unless message.match?(/acc|account|рахунок|счет/i)

      raise BankAccounts::AccountFilterUnsupportedError, message
    end

    # Map PrivatBank API fields to our Transaction attributes
    def map_transaction(item)
      amount = item['SUM'].to_f
      {
        external_id: item['REF'],
        amount:,
        direction:   amount.negative? ? :expense : :income,
        description: item['DESCRIPTION'],
        occurred_on: Date.parse(item['DATE_TIME_DAT_OD_TIM_P']),
        currency:    :UAH,
        status:      :confirmed,
        raw_data:    item
      }
    end

    def client
      @client ||= build_client(
        url:     API_URL,
        headers: { 'token' => @account.access_token, 'Content-Type' => 'application/json;charset=utf8' }
      )
    end
  end
end
