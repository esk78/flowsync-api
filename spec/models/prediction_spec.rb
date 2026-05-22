# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Prediction, type: :model do
  it { is_expected.to belong_to(:user) }
  it { is_expected.to validate_presence_of(:predicted_for) }
  it { is_expected.to validate_numericality_of(:risk_score).is_greater_than_or_equal_to(0).is_less_than_or_equal_to(1).allow_nil }

  it 'maps score thresholds to statuses' do
    expect(described_class.status_from_score(0.2)).to eq(:low_risk)
    expect(described_class.status_from_score(0.5)).to eq(:medium_risk)
    expect(described_class.status_from_score(0.8)).to eq(:high_risk)
  end

  it 'scopes high risk and monthly predictions' do
    high = create(:prediction, :high_risk, predicted_for: Date.current)
    create(:prediction, predicted_for: 2.months.ago)

    expect(described_class.high_risk).to include(high)
    expect(described_class.for_month(Date.current)).to contain_exactly(high)
  end
end
