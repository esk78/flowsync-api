# frozen_string_literal: true

require 'rails_helper'

RSpec.describe BankSync::BaseBankService do
  let(:account) { create(:account) }
  let(:service) { described_class.new(account) }

  it 'requires subclasses to implement call' do
    expect { service.call }.to raise_error(NotImplementedError)
  end

  it 'updates account balance and sync timestamp' do
    service.send(:update_balance, 123.45)

    expect(account.reload.balance).to eq(123.45)
    expect(account.synced_at).to be_present
  end

  it 'upserts transactions by external_id without duplicates' do
    attrs = {
      external_id: 'tx-1',
      amount:      -100,
      direction:   :expense,
      description: 'Initial',
      occurred_on: Date.current,
      currency:    :UAH,
      status:      :confirmed
    }

    transaction = service.send(:upsert_transaction, attrs)
    updated = service.send(:upsert_transaction, attrs.merge(description: 'Updated'))

    expect(updated.id).to eq(transaction.id)
    expect(account.transactions.count).to eq(1)
    expect(updated.reload.description).to eq('Updated')
  end
end
