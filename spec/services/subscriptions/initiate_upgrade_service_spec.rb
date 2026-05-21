# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Subscriptions::InitiateUpgradeService do
  let(:user) { create(:user) }
  let(:subscription) { user.subscription }

  before do
    allow(ENV).to receive(:fetch).and_call_original
    allow(ENV).to receive(:fetch).with('LIQPAY_PUBLIC_KEY').and_return('public-test-key')
    allow(ENV).to receive(:fetch).with('LIQPAY_PRIVATE_KEY').and_return('private-test-key')
    allow(ENV).to receive(:fetch).with('FRONTEND_URL').and_return('https://app.example.test')
    allow(ENV).to receive(:fetch).with('API_URL').and_return('https://api.example.test')
  end

  it 'creates and persists a unique LiqPay order id' do
    result = described_class.new(subscription:, plan: 'starter').call

    expect(result[:order_id]).to match(/\Aflowsync-#{user.id}-[a-f0-9]{12}\z/)
    expect(subscription.reload.liqpay_order_id).to eq(result[:order_id])
  end

  it 'builds a signed checkout URL with starter payload fields' do
    result = described_class.new(subscription:, plan: 'starter').call
    payload = decoded_liqpay_payload(result[:payment_url])

    expect(result[:payment_url]).to include('https://www.liqpay.ua/api/3/checkout')
    expect(result[:payment_url]).to include('signature=')
    expect(payload).to include(
      'public_key' => 'public-test-key',
      'action' => 'subscribe',
      'amount' => 299,
      'currency' => 'UAH',
      'description' => 'FlowSync Starter plan',
      'order_id' => result[:order_id],
      'result_url' => 'https://app.example.test/settings/billing?status=success',
      'server_url' => 'https://api.example.test/api/v1/webhooks/liqpay'
    )
  end

  it 'uses the correct amount for pro' do
    result = described_class.new(subscription:, plan: 'pro').call

    expect(decoded_liqpay_payload(result[:payment_url])['amount']).to eq(699)
  end

  it 'rejects invalid plan names' do
    expect {
      described_class.new(subscription:, plan: 'enterprise').call
    }.to raise_error(Subscriptions::InvalidPlanError, /not a valid paid plan/)
  end

  it 'rejects same-plan upgrades' do
    subscription.update!(plan: :starter)

    expect {
      described_class.new(subscription:, plan: 'starter').call
    }.to raise_error(Subscriptions::InvalidPlanError, /already on this plan/)
  end

  def decoded_liqpay_payload(url)
    query = Rack::Utils.parse_query(URI.parse(url).query)
    JSON.parse(Base64.strict_decode64(query.fetch('data')))
  end
end
