# frozen_string_literal: true

module Api
  module V1
    class PredictionsController < BaseController
      before_action :require_predictions_feature!
      before_action :set_prediction, only: %i[show]

      # GET /api/v1/predictions
      def index
        predictions = policy_scope(Prediction).order(created_at: :desc)
        paginated   = paginate(predictions)

        render json: Api::V1::PredictionSerializer
                       .new(paginated, meta: pagination_meta(paginated))
                       .serializable_hash
      end

      # GET /api/v1/predictions/latest
      def latest
        prediction = current_user.predictions.order(created_at: :desc).first
        authorize prediction || Prediction.new(user: current_user)

        if prediction
          render json: Api::V1::PredictionSerializer.new(prediction).serializable_hash
        else
          render json: { data: nil, meta: { message: 'No predictions yet. Trigger one manually.' } }
        end
      end

      # POST /api/v1/predictions/generate
      def generate
        authorize Prediction.new(user: current_user)

        job_id = AiPredictJob.perform_later(current_user.id).job_id

        render json: {
          meta: {
            status:  'queued',
            job_id:,
            message: 'Prediction will be ready in ~30 seconds'
          }
        }, status: :accepted
      end

      # GET /api/v1/predictions/:id
      def show
        authorize @prediction
        render json: Api::V1::PredictionSerializer.new(@prediction).serializable_hash
      end

      private

      def set_prediction
        @prediction = current_user.predictions.find(params[:id])
      end

      # Gate the entire controller behind the subscription plan feature flag
      def require_predictions_feature!
        return if current_user.subscription&.features&.dig(:predictions)

        render_error(
          'payment_required',
          'Predictions are available on Starter and Pro plans',
          :payment_required
        )
      end
    end
  end
end
