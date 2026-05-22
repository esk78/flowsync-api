# frozen_string_literal: true

require 'rails_helper'

RSpec.describe BankSync::MonobankService do
  let(:account) { create(:account, :monobank, synced_at: nil) }
  let(:service) { described_class.new(account) }

  it 'maps Monobank transactions to signed amounts and directions' do
    mapped = service.send(
      :map_transaction,
      {
        'id' => 'mono-1',
        'amount' => -12_345,
        'description' => 'Office',
        'time' => Time.utc(2026, 5, 21).to_i
      }
    )

    expect(mapped).to include(
      external_id: 'mono-1',
      amount:      -123.45,
      direction:   :expense,
      status:      :confirmed,
      currency:    :UAH,
      occurred_on: Date.new(2026, 5, 21)
    )
  end

  it 'imports statements, updates balance, and avoids duplicate transactions' do
    client = instance_double(Faraday::Connection)
    client_info = instance_double(
      Faraday::Response,
      body: { 'accounts' => [{ 'currencyCode' => 980, 'balance' => 55_000 }] }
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
    allow(client).to receive(:get).with(%r{\A/personal/statement/0/}).and_return(statement)

    2.times { service.call }

    expect(account.reload).to have_attributes(balance: 550, synced_at: be_present)
    expect(account.transactions.count).to eq(1)
    expect(account.transactions.first).to have_attributes(amount: 100, direction: 'income')
  end

  it 'logs and raises Faraday errors' do
    allow(service).to receive(:client).and_raise(Faraday::ConnectionFailed, 'down')
    allow(Rails.logger).to receive(:error)

    expect { service.call }.to raise_error(Faraday::ConnectionFailed)
    expect(Rails.logger).to have_received(:error).with(/Monobank sync failed/)
  end
end
