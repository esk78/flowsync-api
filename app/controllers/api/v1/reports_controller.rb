# frozen_string_literal: true

module Api
  module V1
    class ReportsController < BaseController
      before_action :require_reports_feature!
      before_action :set_report, only: %i[show]

      # GET /api/v1/reports
      def index
        reports   = policy_scope(Report).order(created_at: :desc)
        paginated = paginate(reports)

        render json: Api::V1::ReportSerializer
                       .new(paginated, meta: pagination_meta(paginated))
                       .serializable_hash
      end

      # GET /api/v1/reports/:id
      def show
        authorize @report
        render json: Api::V1::ReportSerializer.new(@report).serializable_hash
      end

      # POST /api/v1/reports
      def create
        report = current_user.reports.build(report_params)
        authorize report

        unless report.save
          render_unprocessable(report.errors.messages) and return
        end

        ReportGenJob.perform_later(report.id)

        render json: {
          data: Api::V1::ReportSerializer.new(report).serializable_hash[:data],
          meta: { poll_url: "/api/v1/reports/#{report.id}" }
        }, status: :accepted
      end

      private

      def set_report
        @report = current_user.reports.find(params[:id])
      end

      def report_params
        params.require(:report).permit(
          :report_type,
          :period_start,
          :period_end,
          :format
        )
      end

      def require_reports_feature!
        return if current_user.subscription.features[:reports]

        render_error(
          'payment_required',
          'Reports are available on the Pro plan',
          :payment_required
        )
      end
    end
  end
end
