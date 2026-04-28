# frozen_string_literal: true

# Scheduled hourly via sidekiq.yml — enqueues BankSyncJob for every
# account that has not been synced within the last hour.
class BankSyncAllJob < ApplicationJob
  queue_as :default

  def perform
    Account.needs_sync.find_each do |account|
      BankSyncJob.perform_later(account.id)
    end
  end
end
