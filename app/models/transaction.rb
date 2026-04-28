# frozen_string_literal: true

class Transaction < ApplicationRecord
  # Associations
  belongs_to :account
  belongs_to :category, optional: true  # can be uncategorized

  # Delegate user access through account for policy checks
  delegate :user, :user_id, to: :account

  # Enums
  enum :direction, { income: 0, expense: 1, transfer: 2 }, default: :expense
  enum :status,    { pending: 0, confirmed: 1, cancelled: 2 }, default: :confirmed
  enum :currency,  { UAH: 0, USD: 1, EUR: 2 }, default: :UAH

  # Validations
  validates :amount,      presence: true,
            numericality: { other_than: 0, message: 'cannot be zero' }
  validates :direction,   presence: true
  validates :status,      presence: true
  validates :occurred_on, presence: true

  # Prevent importing the same bank transaction twice
  validates :external_id, uniqueness: {
    scope:   :account_id,
    message: 'already imported'
  }, allow_blank: true

  # Scopes — date filtering
  scope :for_period,  ->(from, to) { where(occurred_on: from..to) }
  scope :this_month,  -> { for_period(Date.current.beginning_of_month, Date.current.end_of_month) }
  scope :last_30_days, -> { for_period(30.days.ago.to_date, Date.current) }

  # Scopes — direction
  scope :incomes,   -> { where(direction: :income) }
  scope :expenses,  -> { where(direction: :expense) }

  # Scopes — status
  scope :confirmed, -> { where(status: :confirmed) }
  scope :pending,   -> { where(status: :pending) }

  # Scopes — category
  scope :uncategorized, -> { where(category_id: nil) }
  scope :categorized,   -> { where.not(category_id: nil) }

  # Default ordering — newest first
  scope :recent,    -> { order(occurred_on: :desc, created_at: :desc) }

  # Returns absolute value of amount — amount is always stored as signed
  def amount_abs
    amount.abs
  end

  # Returns true when transaction reduces the account balance
  def debit?
    expense? || (transfer? && amount.negative?)
  end

  # Aggregate helpers used by CashFlowPredictorService
  def self.total_income(from: 30.days.ago, to: Date.current)
    incomes.confirmed.for_period(from, to).sum(:amount)
  end

  def self.total_expenses(from: 30.days.ago, to: Date.current)
    expenses.confirmed.for_period(from, to).sum(:amount).abs
  end
end
