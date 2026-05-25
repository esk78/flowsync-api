# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Api::V1::AccountSerializer do
  it 'omits sensitive fields and exposes safe display metadata' do
    account = create(
      :account,
      :synced,
      access_token: 'secret',
      external_account_label: 'black • 5375••••1234',
      external_account_mask: '5375••••1234',
      external_account_iban: 'UA733220010000026201234567890',
      external_account_owner: 'Client LLC'
    )
    attributes = described_class.new(account).serializable_hash.dig(:data, :attributes)

    expect(attributes).not_to have_key(:access_token)
    expect(attributes).not_to have_key(:external_account_iban)
    expect(attributes).to include(
      external_account_label: 'black • 5375••••1234',
      external_account_mask: '5375••••1234',
      external_account_owner: 'Client LLC'
    )
    expect(attributes[:sync_status]).to eq('synced')
  end
end
