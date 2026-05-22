# frozen_string_literal: true

require 'rails_helper'

RSpec.describe TransactionPolicy do
  let(:user) { create(:user) }
  let(:account) { create(:account, user:) }
  let(:transaction) { create(:transaction, account:) }
  let(:other_transaction) { create(:transaction) }

  it 'allows owners to view and update transactions' do
    policy = described_class.new(user, transaction)

    expect(policy).to be_show
    expect(policy).to be_update
  end

  it 'denies other users' do
    policy = described_class.new(user, other_transaction)

    expect(policy).not_to be_show
    expect(policy).not_to be_update
  end

  it 'scopes records to transactions for current user accounts' do
    transaction
    other_transaction

    expect(described_class::Scope.new(user, Transaction).resolve).to contain_exactly(transaction)
  end
end
