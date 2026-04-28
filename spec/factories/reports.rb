# frozen_string_literal: true

FactoryBot.define do
  factory :report do
    user
    report_type  { :cash_flow }
    format       { :pdf }
    status       { :processing }
    period_start { 1.month.ago.beginning_of_month.to_date }
    period_end   { 1.month.ago.end_of_month.to_date }
    file_url     { nil }

    trait :ready do
      status   { :ready }
      file_url { "https://storage.flowsync.app/reports/#{SecureRandom.uuid}.pdf" }
    end

    trait :failed do
      status { :failed }
    end

    trait :csv do
      format { :csv }
    end

    trait :profit_loss do
      report_type { :profit_loss }
    end
  end
end
