# frozen_string_literal: true

FactoryBot.define do
  factory :prediction do
    user
    predicted_for    { 14.days.from_now.to_date }
    projected_balance { Faker::Number.decimal(l_digits: 4, r_digits: 2) }
    risk_score       { Faker::Number.between(from: 0.0, to: 0.39) }
    status           { :low_risk }
    factors          { [] }

    trait :high_risk do
      risk_score { Faker::Number.between(from: 0.71, to: 1.0) }
      status     { :high_risk }
      factors do
        [
          { type: 'recurring_expense', label: 'Rent', amount: -8500.0, expected_on: 20.days.from_now.to_s }
        ]
      end
    end

    trait :medium_risk do
      risk_score { Faker::Number.between(from: 0.41, to: 0.69) }
      status     { :medium_risk }
    end

    trait :processing do
      risk_score        { nil }
      projected_balance { nil }
      status            { :processing }
    end
  end
end
