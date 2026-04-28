# frozen_string_literal: true

module Subscriptions
  InvalidPlanError = Class.new(StandardError)

  PLAN_PRICES = {
    'starter' => 299,
    'pro'     => 699
  }.freeze

  class InitiateUpgradeService
    def initialize(subscription:, plan:)
      @subscription = subscription
      @plan         = plan.to_s
    end

    def call
      validate_plan!

      order_id = "flowsync-#{@subscription.user_id}-#{SecureRandom.hex(6)}"
      amount   = PLAN_PRICES.fetch(@plan)

      @subscription.update!(liqpay_order_id: order_id)

      {
        payment_url: build_liqpay_url(order_id:, amount:),
        order_id:
      }
    end

    private

    def validate_plan!
      unless PLAN_PRICES.key?(@plan)
        raise InvalidPlanError, "'#{@plan}' is not a valid paid plan"
      end

      if @subscription.plan == @plan
        raise InvalidPlanError, 'You are already on this plan'
      end
    end

    def build_liqpay_url(order_id:, amount:)
      data = Base64.strict_encode64({
                                      version:     3,
                                      public_key:  ENV.fetch('LIQPAY_PUBLIC_KEY'),
                                      action:      'subscribe',
                                      amount:,
                                      currency:    'UAH',
                                      description: "FlowSync #{@plan.capitalize} plan",
                                      order_id:,
                                      result_url:  "#{ENV.fetch('FRONTEND_URL')}/settings/billing?status=success",
                                      server_url:  "#{ENV.fetch('API_URL')}/api/v1/webhooks/liqpay"
                                    }.to_json)

      signature = Base64.strict_encode64(
        Digest::SHA1.digest("#{ENV.fetch('LIQPAY_PRIVATE_KEY')}#{data}#{ENV.fetch('LIQPAY_PRIVATE_KEY')}")
      )

      "https://www.liqpay.ua/api/3/checkout?data=#{data}&signature=#{signature}"
    end
  end
end
