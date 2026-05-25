# frozen_string_literal: true

require 'rails_helper'
require Rails.root.join('app/services/bank_accounts/selection_resolver')

RSpec.describe BankAccounts::SelectionResolver do
  it 'returns backend-derived Monobank metadata for the selected external account id' do
    preview = instance_double(
      BankAccounts::MonobankPreviewService,
      call: {
        data: [
          {
            id: 'mono-a',
            label: 'forged-safe-label',
            mask: '5375••••1234',
            iban: 'UA733220010000026201234567890',
            owner: 'Client LLC',
            currency: 'USD'
          }
        ],
        meta: { manual_entry_required: false }
      }
    )
    allow(BankAccounts::MonobankPreviewService).to receive(:new)
      .with(access_token: 'token')
      .and_return(preview)

    result = described_class.new(
      bank_slug: 'monobank',
      access_token: 'token',
      external_account_id: 'mono-a'
    ).call

    expect(result).to eq(
      external_account_id: 'mono-a',
      external_account_label: 'forged-safe-label',
      external_account_mask: '5375••••1234',
      external_account_iban: 'UA733220010000026201234567890',
      external_account_owner: 'Client LLC',
      currency: 'USD'
    )
  end

  it 'rejects a Monobank selected id that is not present in preview data' do
    preview = instance_double(
      BankAccounts::MonobankPreviewService,
      call: { data: [{ id: 'mono-a' }], meta: { manual_entry_required: false } }
    )
    allow(BankAccounts::MonobankPreviewService).to receive(:new).and_return(preview)

    resolver = described_class.new(
      bank_slug: 'monobank',
      access_token: 'token',
      external_account_id: 'mono-missing'
    )

    expect { resolver.call }.to raise_error(BankAccounts::AccountNotFoundError)
  end

  it 'normalizes manual PrivatBank account input' do
    result = described_class.new(
      bank_slug: 'privatbank',
      access_token: 'token',
      external_account_iban: ' ua12 3456789012345678901234567 '
    ).call

    expect(result).to include(
      external_account_id: 'UA123456789012345678901234567',
      external_account_iban: 'UA123456789012345678901234567',
      external_account_mask: '••••4567'
    )
  end

  it 'rejects invalid manual PrivatBank account input' do
    resolver = described_class.new(
      bank_slug: 'privatbank',
      access_token: 'token',
      external_account_iban: 'not-an-account'
    )

    expect { resolver.call }.to raise_error(BankAccounts::ManualAccountInvalidError)
  end
end
