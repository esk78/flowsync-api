# frozen_string_literal: true

require 'rails_helper'

RSpec.describe AiPredictJob, type: :job do
  it 'calls the prediction service for an existing user' do
    user = create(:user, :starter)
    service = instance_double(Ai::CashFlowPredictorService, call: true)

    allow(Ai::CashFlowPredictorService).to receive(:new).with(user).and_return(service)

    described_class.perform_now(user.id)

    expect(service).to have_received(:call)
  end

  it 'discards missing users' do
    expect {
      described_class.perform_now(-1)
    }.not_to raise_error
  end

  it 'skips blocked users' do
    user = create(:user, :starter, :blocked)

    expect(Ai::CashFlowPredictorService).not_to receive(:new)

    described_class.perform_now(user.id)
  end

  it 'discards non-retryable provider errors' do
    user = create(:user, :starter)
    service = instance_double(Ai::CashFlowPredictorService)

    allow(Ai::CashFlowPredictorService).to receive(:new).with(user).and_return(service)
    allow(service).to receive(:call).and_raise(Ai::NonRetryableProviderError, 'bad config')

    expect {
      described_class.perform_now(user.id)
    }.not_to raise_error
  end
end
