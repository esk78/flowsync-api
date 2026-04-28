# frozen_string_literal: true

FactoryBot.define do
  factory :account do
    user
    sequence(:name) { |n| "#{Faker::Company.name} #{n}" }
    sequence(:bank_slug) { |n| %w[monobank privatbank][n % 2] }
    currency     { :UAH }
    balance      { Faker::Number.decimal(l_digits: 4, r_digits: 2) }
    access_token { SecureRandom.hex(20) }

    trait :monobank do
      bank_slug { 'monobank' }
    end

    trait :privatbank do
      bank_slug { 'privatbank' }
    end

    trait :synced do
      synced_at { 30.minutes.ago }
    end

    trait :needs_sync do
      synced_at { 2.hours.ago }
    end

    trait :stale do
      synced_at { 1.day.ago }
    end
  end
end
