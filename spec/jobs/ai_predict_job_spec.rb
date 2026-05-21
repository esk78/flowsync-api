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
end
