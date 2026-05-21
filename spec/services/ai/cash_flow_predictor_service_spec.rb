# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Ai::CashFlowPredictorService do
  include ActiveSupport::Testing::TimeHelpers

  let(:user) { create(:user, :starter) }
  let!(:account) { create(:account, user:, balance: 1200) }

  before do
    stub_const('Anthropic', Module.new) unless defined?(Anthropic)
    stub_const('Anthropic::Client', class_double('Anthropic::Client'))
    allow(ENV).to receive(:fetch).and_call_original
    allow(ENV).to receive(:fetch).with('ANTHROPIC_API_KEY').and_return('anthropic-test-key')
  end

  after { travel_back }

  it 'creates a prediction from valid AI JSON and maps risk status' do
    travel_to Time.zone.local(2026, 5, 21, 10, 0, 0) do
      stub_ai_response(projected_balance: 500, risk_score: 0.65, factors: [])

      prediction = described_class.new(user).call

      expect(prediction).to have_attributes(
        predicted_for: Date.new(2026, 6, 4),
        projected_balance: 500,
        risk_score: 0.65,
        status: 'medium_risk'
      )
    end
  end

  it 'enqueues an alert only for high risk predictions' do
    stub_ai_response(projected_balance: -100, risk_score: 0.9, factors: [])

    expect {
      described_class.new(user).call
    }.to have_enqueued_job(AlertJob)
  end

  it 'does not enqueue an alert for lower risk predictions' do
    stub_ai_response(projected_balance: 1000, risk_score: 0.2, factors: [])

    expect {
      described_class.new(user).call
    }.not_to have_enqueued_job(AlertJob)
  end

  it 'raises on invalid AI JSON' do
    client = instance_double('Anthropic::Client')
    response = instance_double('AnthropicResponse', content: [instance_double('Content', text: 'not-json')])

    allow(Anthropic::Client).to receive(:new).and_return(client)
    allow(client).to receive(:messages).and_return(response)

    expect {
      described_class.new(user).call
    }.to raise_error(RuntimeError, /AI returned invalid JSON/)
  end

  def stub_ai_response(projected_balance:, risk_score:, factors:)
    client = instance_double('Anthropic::Client')
    response = instance_double(
      'AnthropicResponse',
      content: [instance_double('Content', text: { projected_balance:, risk_score:, factors: }.to_json)]
    )

    allow(Anthropic::Client).to receive(:new).with(api_key: 'anthropic-test-key').and_return(client)
    allow(client).to receive(:messages).with(
      hash_including(
        model: 'claude-sonnet-4-20250514',
        messages: [hash_including(role: 'user', content: include('Current total balance: 1200.0 UAH'))]
      )
    ).and_return(response)
  end
end
