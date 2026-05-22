# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Api::V1::AccountSerializer do
  it 'omits access_token and exposes sync_status' do
    account = create(:account, :synced, access_token: 'secret')
    attributes = described_class.new(account).serializable_hash.dig(:data, :attributes)

    expect(attributes).not_to have_key(:access_token)
    expect(attributes[:sync_status]).to eq('synced')
  end
end
