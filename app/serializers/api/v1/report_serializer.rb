# frozen_string_literal: true

module Api
  module V1
    class ReportSerializer
      include JSONAPI::Serializer

      set_type :report

      attributes :report_type,
                 :format,
                 :status,
                 :period_start,
                 :period_end,
                 :file_url,
                 :created_at

      # Tell the frontend whether polling should continue
      attribute :ready do |report|
        report.ready?
      end
    end
  end
end
