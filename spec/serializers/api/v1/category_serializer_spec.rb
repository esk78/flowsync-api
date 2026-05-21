# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Api::V1::CategorySerializer do
  it 'exposes deletable and label' do
    category = create(:category, name: 'Food', icon: 'F')
    attributes = described_class.new(category).serializable_hash.dig(:data, :attributes)

    expect(attributes[:deletable]).to be(true)
    expect(attributes[:label]).to eq('F Food')
  end
end
