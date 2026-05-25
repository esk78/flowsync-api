# frozen_string_literal: true

require 'rails_helper'
require Rails.root.join('app/services/bank_accounts/privatbank_preview_service')

RSpec.describe BankAccounts::PrivatbankPreviewService do
  it 'returns manual entry fallback without enumerating accounts' do
    result = described_class.new(access_token: 'secret').call

    expect(result).to eq(data: [], meta: { manual_entry_required: true })
    expect(result.to_s).not_to include('secret')
  end
end
