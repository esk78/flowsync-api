# frozen_string_literal: true

class BankSyncJob < ApplicationJob
  queue_as :default

  # Retry up to 3 times with exponential backoff before giving up
  retry_on StandardError, wait: :polynomially_longer, attempts: 3

  # Discard if the account was deleted before the job ran
  discard_on ActiveRecord::RecordNotFound

  def perform(account_id)
    account = Account.find(account_id)
    service = bank_service_for(account)

    service.call
  end

  private

  # Resolve the correct service class based on the account's bank_slug
  def bank_service_for(account)
    klass = case account.bank_slug
    when 'monobank'   then BankSync::MonobankService
    when 'privatbank' then BankSync::PrivatbankService
    else raise ArgumentError, "Unknown bank_slug: #{account.bank_slug}"
    end

    klass.new(account)
  end
end
