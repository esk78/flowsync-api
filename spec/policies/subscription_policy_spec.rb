# frozen_string_literal: true

require 'rails_helper'

RSpec.describe SubscriptionPolicy do
  let(:user) { create(:user) }
  let(:subscription) { user.subscription }
  let(:other_user) { create(:user) }
  let(:other_subscription) { other_user.subscription }

  it 'allows owners to view and upgrade their subscription' do
    policy = described_class.new(user, subscription)

    expect(policy).to be_show
    expect(policy).to be_upgrade
  end

  it 'allows non-free owners to cancel' do
    subscription.update!(plan: :pro)

    expect(described_class.new(user, subscription)).to be_cancel
  end

  it 'denies cancelling a free subscription' do
    expect(described_class.new(user, subscription)).not_to be_cancel
  end

  it 'denies other users' do
    policy = described_class.new(user, other_subscription)

    expect(policy).not_to be_show
    expect(policy).not_to be_upgrade
    expect(policy).not_to be_cancel
  end

  it 'scopes records to the current user' do
    subscription
    other_subscription

    expect(described_class::Scope.new(user, Subscription).resolve).to contain_exactly(subscription)
  end
end
