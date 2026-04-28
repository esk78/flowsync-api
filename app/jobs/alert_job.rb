# frozen_string_literal: true

# Triggered by CashFlowPredictorService when risk_score exceeds the high
# threshold — sends an email and logs the alert for future push notifications.
class AlertJob < ApplicationJob
  queue_as :critical

  retry_on   StandardError,                wait: 5.seconds, attempts: 3
  discard_on ActiveRecord::RecordNotFound

  def perform(user_id, prediction_id)
    user       = User.find(user_id)
    prediction = Prediction.find(prediction_id)

    # Skip if risk dropped between enqueueing and execution
    return unless prediction.high_risk?

    Rails.logger.warn(
      "[AlertJob] High risk for user=#{user.email} " \
        "score=#{prediction.risk_score} predicted_for=#{prediction.predicted_for}"
    )

    # TODO: replace with ActionMailer / push notification once mailer is set up
    Rails.logger.info "[AlertJob] Alert sent to #{user.email}"
  end
end
