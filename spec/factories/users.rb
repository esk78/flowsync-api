# frozen_string_literal: true

FactoryBot.define do
  factory :user do
    full_name { Faker::Name.name }
    email     { Faker::Internet.unique.email }
    password  { 'Password1!' }
    phone     { '+380991234567' }
    plan      { :free }

    # Skip after_create callbacks in unit tests that don't need them
    trait :starter do
      after(:create) do |user|
        if user.subscription.nil?
          user.create_subscription!(
            plan:               :starter,
            status:             :active,
            current_period_end: 1.month.from_now
          )
        else
          user.subscription.update!(
            plan:               :starter,
            status:             :active,
            current_period_end: 1.month.from_now
          )
        end
        user.update!(plan: :starter)
      end
    end

    trait :pro do
      after(:create) do |user|
        if user.subscription.nil?
          user.create_subscription!(
            plan:               :pro,
            status:             :active,
            current_period_end: 1.month.from_now
          )
        else
          user.subscription.update!(
            plan:               :pro,
            status:             :active,
            current_period_end: 1.month.from_now
          )
        end
        user.update!(plan: :pro)
      end
    end

    # Skip heavy after_create callbacks in pure model unit tests
    trait :without_callbacks do
      after(:build) do |user|
        user.class.skip_callback(:create, :after, :seed_system_categories, raise: false)
        user.class.skip_callback(:create, :after, :create_default_subscription, raise: false)
      end
    end
  end
end
