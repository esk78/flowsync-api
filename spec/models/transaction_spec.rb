# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Transaction, type: :model do
  subject(:transaction) { build(:transaction) }

  describe 'associations' do
    it { is_expected.to belong_to(:account) }
    it { is_expected.to belong_to(:category).optional }
  end

  describe 'validations' do
    it { is_expected.to validate_presence_of(:amount) }
    it { is_expected.to validate_presence_of(:occurred_on) }

    it 'rejects zero amount' do
      transaction.amount = 0
      expect(transaction).not_to be_valid
      expect(transaction.errors[:amount]).to include('cannot be zero')
    end

    it 'rejects duplicate external_id for same account' do
      existing = create(:transaction, external_id: 'bank-tx-001')
      duplicate = build(:transaction, account: existing.account, external_id: 'bank-tx-001')
      expect(duplicate).not_to be_valid
    end
  end

  describe 'scopes' do
    let!(:expense) { create(:transaction, :expense) }
    let!(:income) { create(:transaction, :income) }
    let!(:uncategorized) { create(:transaction, :uncategorized) }

    it 'filters expenses' do
      expect(Transaction.expenses).to include(expense)
    end

    it 'filters incomes' do
      expect(Transaction.incomes).to include(income)
    end

    it 'filters uncategorized' do
      expect(Transaction.uncategorized).to include(uncategorized)
    end
  end

  describe '#debit?' do
    it 'returns true for expense' do
      expect(build(:transaction, direction: :expense)).to be_debit
    end

    it 'returns false for income' do
      expect(build(:transaction, :income)).not_to be_debit
    end
  end
end
