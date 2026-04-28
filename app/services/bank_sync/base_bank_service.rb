# frozen_string_literal: true

module BankSync
  class BaseBankService
    def initialize(account)
      @account = account
    end

    # Subclasses must implement this method
    def call
      raise NotImplementedError, "#{self.class} must implement #call"
    end

    private

    # Update the account balance and mark it as synced
    def update_balance(new_balance)
      @account.update!(balance: new_balance, synced_at: Time.current)
    end

    # Insert or update a transaction by external_id to prevent duplicates
    def upsert_transaction(attrs)
      txn = Transaction.find_or_initialize_by(
        account_id:  @account.id,
        external_id: attrs[:external_id]
      )
      txn.update!(attrs.except(:external_id))
      txn
    end

    # Build a Faraday connection with common options
    def build_client(url:, headers: {})
      Faraday.new(url:) do |f|
        headers.each { |k, v| f.headers[k] = v }
        f.request  :retry, max: 2, interval: 0.5
        f.response :json
        f.response :raise_error
      end
    end
  end
end
