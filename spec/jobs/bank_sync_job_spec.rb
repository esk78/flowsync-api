# frozen_string_literal: true

require 'rails_helper'

RSpec.describe BankSyncJob, type: :job do
  it 'dispatches Monobank accounts to MonobankService' do
    account = create(:account, :monobank)
    service = instance_double(BankSync::MonobankService, call: true)

    allow(BankSync::MonobankService).to receive(:new).with(account).and_return(service)

    described_class.perform_now(account.id)

    expect(service).to have_received(:call)
  end

  it 'dispatches PrivatBank accounts to PrivatbankService' do
    account = create(:account, :privatbank)
    service = instance_double(BankSync::PrivatbankService, call: true)

    allow(BankSync::PrivatbankService).to receive(:new).with(account).and_return(service)

    described_class.perform_now(account.id)

    expect(service).to have_received(:call)
  end

  it 'raises for unsupported bank_slug' do
    account = create(:account)
    account.update_column(:bank_slug, 'unsupported')

    expect {
      described_class.new.send(:bank_service_for, account)
    }.to raise_error(ArgumentError, 'Unknown bank_slug: unsupported')
  end

  it 'discards deleted accounts' do
    expect {
      described_class.perform_now(-1)
    }.not_to raise_error
  end
end
