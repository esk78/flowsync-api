# frozen_string_literal: true

require 'rails_helper'

RSpec.describe AccountPolicy do
  let(:user) { create(:user) }
  let(:account) { create(:account, user:) }
  let(:other_account) { create(:account) }

  it 'allows owners to access and mutate their accounts' do
    policy = described_class.new(user, account)

    expect(policy).to be_show
    expect(policy).to be_update
    expect(policy).to be_destroy
    expect(policy).to be_sync
    expect(policy).to be_preview
  end

  it 'denies other users' do
    policy = described_class.new(user, other_account)

    expect(policy).not_to be_show
    expect(policy).not_to be_update
    expect(policy).not_to be_destroy
    expect(policy).not_to be_sync
  end

  it 'scopes records to the current user' do
    account
    other_account

    expect(described_class::Scope.new(user, Account).resolve).to contain_exactly(account)
  end
end
