# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Ai::CashFlowPredictorService do
  include ActiveSupport::Testing::TimeHelpers

  let(:user) { create(:user, :starter) }
  let!(:account) { create(:account, user:, balance: 1200) }

  after { travel_back }

  it 'does not create a prediction when no active AI client exists' do
    before_count = Prediction.count

    expect {
      described_class.new(user).call
    }.to raise_error(Ai::NonRetryableProviderError, /active AI client/)

    expect(Prediction.count).to eq(before_count)
  end

  it 'creates a prediction from valid provider JSON and maps risk status' do
    travel_to Time.zone.local(2026, 5, 21, 10, 0, 0) do
      stub_provider_response(projected_balance: 500, risk_score: 0.65, factors: [])

      prediction = described_class.new(user).call

      expect(prediction).to have_attributes(
        predicted_for: Date.new(2026, 6, 4),
        projected_balance: 500,
        risk_score: 0.65,
        status: 'medium_risk'
      )
    end
  end

  it 'creates a prediction only after valid provider JSON is parsed' do
    stub_provider_response(projected_balance: 1000, risk_score: 0.2, factors: [])

    expect { described_class.new(user).call }.to change(Prediction, :count).by(1)
    expect(user.predictions.last).to be_low_risk
  end

  it 'does not leave a processing prediction when provider JSON is invalid' do
    before_count = Prediction.count
    allow(Ai::ProviderDispatcher).to receive_message_chain(:new, :complete).and_return('not-json')

    expect {
      described_class.new(user).call
    }.to raise_error(Ai::NonRetryableProviderError, /invalid JSON/)

    expect(Prediction.count).to eq(before_count)
  end

  it 'enqueues an alert only for high risk predictions' do
    stub_provider_response(projected_balance: -100, risk_score: 0.9, factors: [])

    expect {
      described_class.new(user).call
    }.to have_enqueued_job(AlertJob)
  end

  it 'does not enqueue an alert for lower risk predictions' do
    stub_provider_response(projected_balance: 1000, risk_score: 0.2, factors: [])

    expect {
      described_class.new(user).call
    }.not_to have_enqueued_job(AlertJob)
  end

  def stub_provider_response(projected_balance:, risk_score:, factors:)
    allow(Ai::ProviderDispatcher).to receive_message_chain(:new, :complete).and_return(
      { projected_balance:, risk_score:, factors: }.to_json
    )
  end
end
