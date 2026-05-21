# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Api::V1::ReportSerializer do
  it 'calculates ready' do
    report = create(:report, :ready)
    attributes = described_class.new(report).serializable_hash.dig(:data, :attributes)

    expect(attributes[:ready]).to be(true)
  end
end
