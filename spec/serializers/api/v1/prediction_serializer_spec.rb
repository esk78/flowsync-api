# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Api::V1::PredictionSerializer do
  it 'calculates risk_percent' do
    prediction = create(:prediction, risk_score: 0.456)
    attributes = described_class.new(prediction).serializable_hash.dig(:data, :attributes)

    expect(attributes[:risk_percent]).to eq(46)
  end
end
