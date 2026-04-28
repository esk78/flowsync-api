# frozen_string_literal: true

class Prediction < ApplicationRecord
  belongs_to :user

  enum :status, {
    low_risk:    0,
    medium_risk: 1,
    high_risk:   2,
    processing:  3
  }, default: :processing

  validates :predicted_for,    presence: true
  validates :risk_score,       numericality: { greater_than_or_equal_to: 0, less_than_or_equal_to: 1 },
            allow_nil: true
  validates :projected_balance, numericality: true, allow_nil: true

  scope :recent,    -> { order(created_at: :desc) }
  scope :high_risk, -> { where(status: :high_risk) }
  scope :for_month, ->(date) { where(predicted_for: date.beginning_of_month..date.end_of_month) }

  # Determines risk band from raw score for display purposes
  def self.status_from_score(score)
    case score
    when 0.0..0.4 then :low_risk
    when 0.4..0.7 then :medium_risk
    else                :high_risk
    end
  end
end
