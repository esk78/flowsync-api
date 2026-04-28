# frozen_string_literal: true

module Subscriptions
  class ProcessLiqpayWebhookService
    SUCCESSFUL_STATUSES = %w[success subscribed].freeze

    def self.call(data)
      new(data).call
    end

    def initialize(data)
      @data = data.with_indifferent_access
    end

    def call
      subscription = Subscription.find_by!(liqpay_order_id: @data[:order_id])

      if SUCCESSFUL_STATUSES.include?(@data[:status])
        activate!(subscription)
      else
        Rails.logger.warn "LiqPay webhook received non-success status: #{@data[:status]}"
      end
    end

    private

    def activate!(subscription)
      plan = detect_plan

      subscription.update!(
        plan:                 plan,
        status:               :active,
        current_period_end:   1.month.from_now,
        cancel_at_period_end: false
      )

      # Keep the user's plan in sync with their subscription
      subscription.user.update!(plan:)
    end

    def detect_plan
      description = @data[:description].to_s.downcase
      if description.include?('pro')      then :pro
      elsif description.include?('starter') then :starter
      else raise "Cannot detect plan from description: #{@data[:description]}"
      end
    end
  end
end
