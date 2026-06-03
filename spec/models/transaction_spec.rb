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
    let!(:pending) { create(:transaction, :pending) }

    it 'filters expenses' do
      expect(Transaction.expenses).to include(expense)
    end

    it 'filters incomes' do
      expect(Transaction.incomes).to include(income)
    end

    it 'filters confirmed transactions through the enum scope' do
      expect(Transaction.confirmed).to include(expense, income, uncategorized)
      expect(Transaction.confirmed).not_to include(pending)
    end

    it 'filters pending transactions through the enum scope' do
      expect(Transaction.pending).to contain_exactly(pending)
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

  describe 'aggregate helpers' do
    let(:account) { create(:account) }

    it 'sums confirmed income and expenses for a period' do
      create(:transaction, :income, account:, amount: 100, occurred_on: Date.current)
      create(:transaction, account:, amount: -40, occurred_on: Date.current)
      create(:transaction, :pending, account:, amount: -10, occurred_on: Date.current)

      expect(described_class.total_income(from: 1.day.ago, to: Date.current)).to eq(100)
      expect(described_class.total_expenses(from: 1.day.ago, to: Date.current)).to eq(40)
    end

    it 'treats negative transfers as debits' do
      transaction = build(:transaction, direction: :transfer, amount: -20)

      expect(transaction).to be_debit
    end
  end
end
