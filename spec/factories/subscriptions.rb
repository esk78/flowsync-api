# frozen_string_literal: true

FactoryBot.define do
  factory :subscription do
    user
    plan                 { :free }
    status               { :active }
    current_period_end   { nil }
    cancel_at_period_end { false }
    liqpay_order_id      { nil }

    trait :starter do
      plan               { :starter }
      current_period_end { 1.month.from_now }
    end

    trait :pro do
      plan               { :pro }
      current_period_end { 1.month.from_now }
    end

    trait :cancelled do
      status               { :cancelled }
      cancel_at_period_end { true }
      current_period_end   { 3.days.from_now }
    end

    trait :expired do
      status             { :past_due }
      current_period_end { 2.days.ago }
    end
  end
end
