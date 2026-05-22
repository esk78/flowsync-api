# frozen_string_literal: true

require 'rails_helper'

RSpec.describe BankSync::PrivatbankService do
  let(:account) { create(:account, :privatbank, synced_at: nil) }
  let(:service) { described_class.new(account) }

  it 'maps PrivatBank transactions to signed amounts and directions' do
    mapped = service.send(
      :map_transaction,
      {
        'REF' => 'pb-1',
        'SUM' => '-250.50',
        'DESCRIPTION' => 'Rent',
        'DATE_TIME_DAT_OD_TIM_P' => '2026-05-21'
      }
    )

    expect(mapped).to include(
      external_id: 'pb-1',
      amount:      -250.50,
      direction:   :expense,
      status:      :confirmed,
      currency:    :UAH,
      occurred_on: Date.new(2026, 5, 21)
    )
  end

  it 'imports transactions and updates balance' do
    client = instance_double(Faraday::Connection)
    transactions = instance_double(
      Faraday::Response,
      body: {
        'StatementsResponse' => {
          'statements' => [
            {
              'REF' => 'pb-1',
              'SUM' => '300.00',
              'DESCRIPTION' => 'Sale',
              'DATE_TIME_DAT_OD_TIM_P' => '2026-05-21'
            }
          ]
        }
      }
    )
    balance = instance_double(Faraday::Response, body: { 'StatementsResponse' => { 'balance' => '700.25' } })

    allow(service).to receive(:client).and_return(client)
    allow(client).to receive(:get).with(
      '/statements/transactions',
      hash_including(:startDate, :endDate, limit: 100)
    ).and_return(transactions)
    allow(client).to receive(:get).with('/statements/balance').and_return(balance)

    service.call

    expect(account.reload).to have_attributes(balance: 700.25, synced_at: be_present)
    expect(account.transactions.first).to have_attributes(amount: 300, direction: 'income')
  end

  it 'logs and raises Faraday errors' do
    allow(service).to receive(:client).and_raise(Faraday::ConnectionFailed, 'down')
    allow(Rails.logger).to receive(:error)

    expect { service.call }.to raise_error(Faraday::ConnectionFailed)
    expect(Rails.logger).to have_received(:error).with(/PrivatBank sync failed/)
  end
end
