# frozen_string_literal: true

FactoryBot.define do
  factory :category do
    user
    sequence(:name) { |n| "#{Faker::Commerce.department(max: 1)} #{n}" }
    sequence(:slug) { |n| "category-#{n}" }
    icon      { '📦' }
    color     { '#1D9E75' }
    kind      { :expense }
    is_system { false }

    trait :income do
      kind  { :income }
      color { '#378ADD' }
    end

    trait :system do
      user      { nil }
      is_system { true }
    end
  end
end
