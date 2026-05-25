# frozen_string_literal: true

require 'rails_helper'
require Rails.root.join('app/services/bank_accounts/errors')

RSpec.describe BankAccounts::MonobankPreviewService do
  let(:client) { instance_double(Faraday::Connection) }
  let(:service) { described_class.new(access_token: 'secret-token', client:) }

  it 'normalizes top-level and managed client accounts while excluding jars' do
    response = instance_double(
      Faraday::Response,
      body: {
        'accounts' => [
          {
            'id' => 'mono-main',
            'type' => 'black',
            'currencyCode' => 980,
            'balance' => 123_456,
            'iban' => 'UA733220010000026201234567890',
            'maskedPan' => ['5375••••1234']
          }
        ],
        'jars' => [
          { 'id' => 'jar-1', 'title' => 'Savings', 'balance' => 1000 }
        ],
        'managedClients' => [
          {
            'name' => 'Client LLC',
            'accounts' => [
              {
                'id' => 'mono-managed',
                'type' => 'white',
                'currencyCode' => 840,
                'balance' => 5000,
                'maskedPan' => ['4444••••1111']
              }
            ]
          }
        ]
      }
    )

    allow(client).to receive(:get).with('/personal/client-info').and_return(response)

    result = service.call

    expect(result[:meta]).to eq(manual_entry_required: false)
    expect(result[:data]).to contain_exactly(
      {
        id: 'mono-main',
        bank_slug: 'monobank',
        label: 'black • 5375••••1234',
        currency: 'UAH',
        balance: 1234.56,
        iban: 'UA733220010000026201234567890',
        mask: '5375••••1234',
        owner: nil,
        source: 'account'
      },
      {
        id: 'mono-managed',
        bank_slug: 'monobank',
        label: 'Client LLC • white • 4444••••1111',
        currency: 'USD',
        balance: 50.0,
        iban: nil,
        mask: '4444••••1111',
        owner: 'Client LLC',
        source: 'managed_client_account'
      }
    )
    expect(result.to_s).not_to include('secret-token')
  end

  it 'skips account-like rows without stable ids' do
    response = instance_double(
      Faraday::Response,
      body: { 'accounts' => [{ 'type' => 'black', 'currencyCode' => 980, 'balance' => 0 }] }
    )

    allow(client).to receive(:get).with('/personal/client-info').and_return(response)

    expect(service.call[:data]).to eq([])
  end

  it 'maps invalid token errors' do
    allow(client).to receive(:get).and_raise(Faraday::UnauthorizedError.new('unauthorized'))

    expect { service.call }.to raise_error(BankAccounts::InvalidTokenError)
  end

  it 'maps rate limit errors' do
    allow(client).to receive(:get).and_raise(Faraday::TooManyRequestsError.new('limited'))

    expect { service.call }.to raise_error(BankAccounts::RateLimitedError)
  end
end
