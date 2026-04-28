# frozen_string_literal: true

module Api
  module V1
    class SubscriptionsController < BaseController
      skip_after_action :verify_policy_scoped, only: :index, raise: false
      before_action :set_subscription

      # GET /api/v1/subscription
      def show
        authorize @subscription
        render json: Api::V1::SubscriptionSerializer.new(@subscription).serializable_hash
      end

      # POST /api/v1/subscription/upgrade
      def upgrade
        authorize @subscription

        result = Subscriptions::InitiateUpgradeService.new(
          subscription: @subscription,
          plan:         params[:plan]
        ).call

        render json: { meta: { payment_url: result[:payment_url], order_id: result[:order_id] } }
      rescue Subscriptions::InvalidPlanError => e
        render_error('unprocessable_content', e.message, :unprocessable_content)
      end

      # POST /api/v1/subscription/cancel
      def cancel
        authorize @subscription

        Subscriptions::CancelService.new(@subscription).call

        render json: Api::V1::SubscriptionSerializer.new(@subscription.reload).serializable_hash
      end

      private

      def set_subscription
        @subscription = current_user.subscription
      end
    end
  end
end
