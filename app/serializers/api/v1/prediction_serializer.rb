# frozen_string_literal: true

module Api
  module V1
    class PredictionSerializer
      include JSONAPI::Serializer

      set_type :prediction

      attributes :predicted_for,
                 :projected_balance,
                 :risk_score,
                 :status,
                 :factors,
                 :created_at

      # Translate 0.0-1.0 score to a UI-friendly percentage
      attribute :risk_percent do |prediction|
        (prediction.risk_score * 100).round if prediction.risk_score
      end
    end
  end
end
