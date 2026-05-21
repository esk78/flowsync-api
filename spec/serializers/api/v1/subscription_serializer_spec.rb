# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Api::V1::SubscriptionSerializer do
  it 'exposes features and expired' do
    subscription = create(:user, :pro).subscription
    attributes = described_class.new(subscription).serializable_hash.dig(:data, :attributes)

    expect(attributes[:features]).to include(reports: true, predictions: true)
    expect(attributes[:expired]).to be(false)
  end
end
