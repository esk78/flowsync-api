# frozen_string_literal: true

class Subscription < ApplicationRecord
  belongs_to :user

  # Enums
  enum :plan,   { free: 0, starter: 1, pro: 2 }
  enum :status, { active: 0, past_due: 1, cancelled: 2, trialing: 3 }

  # Validations
  validates :plan,   presence: true
  validates :status, presence: true

  # One subscription record per user enforced at DB and model level
  validates :user_id, uniqueness: true

  # Scopes
  scope :active, -> { where(status: :active) }

  # Helpers
  def expired?
    current_period_end? && current_period_end < Time.current
  end

  def features
    PLAN_FEATURES.fetch(plan.to_sym)
  end

  PLAN_FEATURES = {
    free:    { max_accounts: 1, predictions: false, reports: false },
    starter: { max_accounts: 3, predictions: true,  reports: false },
    pro:     { max_accounts: 10, predictions: true,  reports: true  }
  }.freeze
end
