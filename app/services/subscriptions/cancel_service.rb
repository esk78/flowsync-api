# frozen_string_literal: true

module Subscriptions
  class CancelService
    def initialize(subscription)
      @subscription = subscription
    end

    def call
      # Do not cancel immediately — keep access until billing period ends
      @subscription.update!(cancel_at_period_end: true)
    end
  end
end
