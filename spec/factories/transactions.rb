# frozen_string_literal: true

FactoryBot.define do
  factory :transaction do
    account
    category    { nil }
    amount      { -Faker::Number.decimal(l_digits: 3, r_digits: 2) }
    currency    { :UAH }
    direction   { :expense }
    status      { :confirmed }
    description { Faker::Commerce.product_name }
    occurred_on { Faker::Date.between(from: 30.days.ago, to: Date.current) }
    external_id { SecureRandom.hex(12) }

    trait :income do
      amount    { Faker::Number.decimal(l_digits: 4, r_digits: 2) }
      direction { :income }
    end

    trait :pending do
      status { :pending }
    end

    trait :uncategorized do
      category { nil }
    end

    trait :with_category do
      association :category
    end

    trait :this_month do
      occurred_on { Faker::Date.between(from: Date.current.beginning_of_month, to: Date.current) }
    end
  end
end
