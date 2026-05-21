# frozen_string_literal: true

require 'rails_helper'

RSpec.describe BankSyncAllJob, type: :job do
  it 'enqueues sync only for accounts that need sync' do
    stale = create(:account, :needs_sync)
    never_synced = create(:account, synced_at: nil)
    synced = create(:account, :synced)

    expect {
      described_class.perform_now
    }.to have_enqueued_job(BankSyncJob).with(stale.id)
      .and have_enqueued_job(BankSyncJob).with(never_synced.id)

    queued_args = ActiveJob::Base.queue_adapter.enqueued_jobs.map { |job| job[:args] }
    expect(queued_args).not_to include([synced.id])
  end
end
