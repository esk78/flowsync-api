# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Api::V1::TransactionSerializer do
  it 'exposes amount_abs and categorized' do
    category = create(:category)
    transaction = create(:transaction, amount: -123.45, category:)
    attributes = described_class.new(transaction).serializable_hash.dig(:data, :attributes)

    expect(attributes[:amount_abs]).to eq(123.45)
    expect(attributes[:categorized]).to be(true)
  end
end
