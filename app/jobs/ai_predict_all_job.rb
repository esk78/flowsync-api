# frozen_string_literal: true

# Scheduled daily at 03:00 — enqueues AiPredictJob for every user
# whose subscription plan includes the predictions feature.
class AiPredictAllJob < ApplicationJob
  queue_as :low

  def perform
    User
      .joins(:subscription)
      .where(users: { blocked_at: nil })
      .where(subscriptions: { plan: [Subscription.plans[:starter], Subscription.plans[:pro]] })
      .find_each do |user|
      AiPredictJob.perform_later(user.id)
    end
  end
end
