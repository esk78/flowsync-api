# frozen_string_literal: true

class Report < ApplicationRecord
  belongs_to :user

  enum :report_type, { cash_flow: 0, profit_loss: 1, tax_summary: 2 }
  enum :format,      { pdf: 0, csv: 1 }
  enum :status,      { processing: 0, ready: 1, failed: 2 }, default: :processing

  validates :report_type, presence: true
  validates :period_start, :period_end, presence: true
  validates :format, presence: true
  validate  :period_end_after_start

  scope :ready,      -> { where(status: :ready) }
  scope :processing, -> { where(status: :processing) }

  def ready?
    status == 'ready' && file_url.present?
  end

  private

  def period_end_after_start
    return unless period_start && period_end

    errors.add(:period_end, 'must be after period_start') if period_end <= period_start
  end
end
