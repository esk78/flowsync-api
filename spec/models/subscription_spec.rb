# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Subscription, type: :model do
  it { is_expected.to belong_to(:user) }
  it { is_expected.to validate_presence_of(:plan) }
  it { is_expected.to validate_presence_of(:status) }

  it 'allows one subscription per user' do
    user = create(:user)
    duplicate = build(:subscription, user:)

    expect(duplicate).not_to be_valid
  end

  it 'filters active subscriptions through the enum scope' do
    active = create(:subscription, user: create(:user, :without_callbacks), status: :active)
    create(:subscription, user: create(:user, :without_callbacks), status: :cancelled)

    expect(described_class.active).to contain_exactly(active)
  end

  it 'exposes plan features' do
    subscription = create(:user, :pro).subscription

    expect(subscription.features).to include(max_accounts: 10, predictions: true, reports: true)
  end

  it 'detects expired subscriptions' do
    subscription = create(:user, :starter).subscription
    subscription.update!(current_period_end: 1.day.ago)

    expect(subscription).to be_expired
  end
end
