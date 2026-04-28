# frozen_string_literal: true

class ReportGenJob < ApplicationJob
  queue_as :default

  retry_on   StandardError,                wait: :polynomially_longer, attempts: 3
  discard_on ActiveRecord::RecordNotFound

  def perform(report_id)
    report = Report.find(report_id)
    ReportGeneratorService.new(report).call
  rescue => e
    # Mark the report as failed so the frontend can show an error state
    report&.update!(status: :failed)
    raise
  end
end
