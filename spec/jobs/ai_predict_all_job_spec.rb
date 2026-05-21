# frozen_string_literal: true

require 'rails_helper'

RSpec.describe AiPredictAllJob, type: :job do
  it 'enqueues predictions only for starter and pro users' do
    free = create(:user)
    starter = create(:user, :starter)
    pro = create(:user, :pro)

    expect {
      described_class.perform_now
    }.to have_enqueued_job(AiPredictJob).with(starter.id)
      .and have_enqueued_job(AiPredictJob).with(pro.id)

    queued_args = ActiveJob::Base.queue_adapter.enqueued_jobs.map { |job| job[:args] }
    expect(queued_args).not_to include([free.id])
  end
end
