# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Api::V1::UserSerializer do
  it 'omits sensitive authentication fields' do
    user = create(:user)
    attributes = described_class.new(user).serializable_hash.dig(:data, :attributes)

    expect(attributes).not_to have_key(:encrypted_password)
    expect(attributes).not_to have_key(:reset_password_token)
    expect(attributes).to include(:email, :confirmed)
  end
end
