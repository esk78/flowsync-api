# frozen_string_literal: true

module Api
  module V1
    class SubscriptionSerializer
      include JSONAPI::Serializer

      set_type :subscription

      attributes :plan,
                 :status,
                 :current_period_end,
                 :cancel_at_period_end

      # Expose the feature flags so the frontend can gate UI elements
      attribute :features do |subscription|
        subscription.features
      end

      attribute :expired do |subscription|
        subscription.expired?
      end
    end
  end
end
