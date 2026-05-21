# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Subscriptions::ProcessLiqpayWebhookService do
  include ActiveSupport::Testing::TimeHelpers

  let(:user) { create(:user, :without_callbacks) }
  let!(:subscription) do
    create(:subscription,
           user:,
           plan:                 :free,
           status:               :active,
           liqpay_order_id:      'order-123',
           cancel_at_period_end: true)
  end

  after { travel_back }

  it 'activates subscription and user plan for a successful payment' do
    travel_to Time.zone.local(2026, 5, 21, 12, 0, 0) do
      described_class.call(
        'order_id' => 'order-123',
        'status' => 'success',
        'description' => 'FlowSync Pro plan'
      )

      expect(subscription.reload).to have_attributes(
        plan:                 'pro',
        status:               'active',
        cancel_at_period_end: false
      )
      expect(subscription.current_period_end).to be_within(1.second).of(1.month.from_now)
      expect(user.reload.plan).to eq('pro')
    end
  end

  it 'activates subscription for subscribed status' do
    described_class.call(
      order_id:    'order-123',
      status:      'subscribed',
      description: 'FlowSync Starter plan'
    )

    expect(subscription.reload.plan).to eq('starter')
    expect(user.reload.plan).to eq('starter')
  end

  it 'leaves subscription unchanged and logs non-success statuses' do
    allow(Rails.logger).to receive(:warn)

    described_class.call(
      order_id:    'order-123',
      status:      'failure',
      description: 'FlowSync Pro plan'
    )

    expect(subscription.reload.plan).to eq('free')
    expect(user.reload.plan).to eq('free')
    expect(Rails.logger).to have_received(:warn).with('LiqPay webhook received non-success status: failure')
  end

  it 'raises for unknown order id' do
    expect {
      described_class.call(order_id: 'missing', status: 'success', description: 'FlowSync Pro plan')
    }.to raise_error(ActiveRecord::RecordNotFound)
  end

  it 'raises when description does not identify a paid plan' do
    expect {
      described_class.call(order_id: 'order-123', status: 'success', description: 'FlowSync Enterprise plan')
    }.to raise_error(RuntimeError, /Cannot detect plan/)
  end
end
