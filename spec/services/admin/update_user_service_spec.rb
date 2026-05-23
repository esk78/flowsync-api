# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Admin::UpdateUserService do
  it 'rejects demoting the last active admin' do
    admin = create(:user, :admin)

    result = described_class.new(admin, { role: 'user' }).call

    expect(result).not_to be_success
    expect(result.errors[:role]).to include('cannot demote the last active admin')
    expect(admin.reload).to be_admin
  end

  it 'creates a missing subscription before applying a plan' do
    user = create(:user)
    user.subscription.destroy!

    result = described_class.new(user, { plan: 'starter' }).call

    expect(result).to be_success
    expect(user.reload.plan).to eq('starter')
    expect(user.subscription).to be_active
    expect(user.subscription.plan).to eq('starter')
  end
end
