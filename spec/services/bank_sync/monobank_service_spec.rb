# frozen_string_literal: true

require 'rails_helper'

RSpec.describe BankSync::MonobankService do
  let(:account) { create(:account, :monobank, external_account_id: 'mono-main', currency: :UAH, synced_at: nil) }
  let(:service) { described_class.new(account) }

  it 'maps Monobank transactions to signed amounts and directions' do
    mapped = service.send(
      :map_transaction,
      {
        'id' => 'mono-1',
        'amount' => -12_345,
        'description' => 'Office',
        'time' => Time.utc(2026, 5, 21).to_i,
        'currencyCode' => 840
      },
      'UAH'
    )

    expect(mapped).to include(
      external_id: 'mono-1',
      amount:      -123.45,
      direction:   :expense,
      status:      :confirmed,
      currency:    'USD',
      occurred_on: Date.new(2026, 5, 21)
    )
  end

  it 'falls back to selected account currency only when item currency is missing' do
    mapped = service.send(
      :map_transaction,
      {
        'id' => 'mono-1',
        'amount' => 1000,
        'description' => 'Office',
        'time' => Time.utc(2026, 5, 21).to_i
      },
      'EUR'
    )

    expect(mapped[:currency]).to eq('EUR')
  end

  it 'raises on unsupported Monobank transaction currencies' do
    expect {
      service.send(
        :map_transaction,
        {
          'id' => 'mono-1',
          'amount' => 1000,
          'description' => 'Office',
          'time' => Time.utc(2026, 5, 21).to_i,
          'currencyCode' => 999
        },
        'UAH'
      )
    }.to raise_error(BankAccounts::UnsupportedCurrencyError)
  end

  it 'imports statements, updates balance, and avoids duplicate transactions' do
    client = instance_double(Faraday::Connection)
    client_info = instance_double(
      Faraday::Response,
      body: { 'accounts' => [{ 'id' => 'mono-main', 'currencyCode' => 980, 'balance' => 55_000 }] }
    )
    statement = instance_double(
      Faraday::Response,
      body: [
        {
          'id' => 'mono-1',
          'amount' => 10_000,
          'description' => 'Sale',
          'time' => Time.current.to_i
        }
      ]
    )

    allow(service).to receive(:client).and_return(client)
    allow(client).to receive(:get).with('/personal/client-info').and_return(client_info)
    allow(client).to receive(:get).with(%r{\A/personal/statement/mono-main/}).and_return(statement)

    2.times { service.call }

    expect(account.reload).to have_attributes(balance: 550, synced_at: be_present)
    expect(account.transactions.count).to eq(1)
    expect(account.transactions.first).to have_attributes(amount: 100, direction: 'income')
  end

  it 'updates balance from a selected managed client account' do
    client = instance_double(Faraday::Connection)
    client_info = instance_double(
      Faraday::Response,
      body: {
        'accounts' => [{ 'id' => 'other', 'currencyCode' => 980, 'balance' => 1 }],
        'managedClients' => [
          { 'accounts' => [{ 'id' => 'mono-main', 'currencyCode' => 978, 'balance' => 88_000 }] }
        ]
      }
    )
    statement = instance_double(Faraday::Response, body: [])

    allow(service).to receive(:client).and_return(client)
    allow(client).to receive(:get).with('/personal/client-info').and_return(client_info)
    allow(client).to receive(:get).with(%r{\A/personal/statement/mono-main/}).and_return(statement)

    service.call

    expect(account.reload.balance).to eq(880)
  end

  it 'fails clearly when the selected account is missing from client info' do
    client = instance_double(Faraday::Connection)
    client_info = instance_double(Faraday::Response, body: { 'accounts' => [{ 'id' => 'other' }] })

    allow(service).to receive(:client).and_return(client)
    allow(client).to receive(:get).with('/personal/client-info').and_return(client_info)

    expect { service.call }.to raise_error(BankAccounts::AccountNotFoundError)
    expect(account.reload.synced_at).to be_nil
  end

  it 'logs and raises Faraday errors' do
    allow(service).to receive(:client).and_raise(Faraday::ConnectionFailed, 'down')
    allow(Rails.logger).to receive(:error)

    expect { service.call }.to raise_error(Faraday::ConnectionFailed)
    expect(Rails.logger).to have_received(:error).with(/Monobank sync failed/)
  end
end
