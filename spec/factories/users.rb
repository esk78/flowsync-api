# frozen_string_literal: true

FactoryBot.define do
  factory :user do
    full_name { Faker::Name.name }
    email     { Faker::Internet.unique.email }
    password  { 'Password1!' }
    phone     { '+380991234567' }
    plan      { :free }

    # Skip after_create callbacks in unit tests that don't need them
    trait :without_callbacks do
      after(:build) { |u| u.class.skip_callback(:create, :after, :seed_system_categories, raise: false) }
    end

    trait :pro do
      plan { :pro }
      after(:create) { |u| u.subscription.update!(plan: :pro, status: :active) }
    end

    trait :starter do
      plan { :starter }
      after(:create) { |u| u.subscription.update!(plan: :starter, status: :active) }
    end
  end
end
