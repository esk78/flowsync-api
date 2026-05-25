# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Account, type: :model do
  it { is_expected.to belong_to(:user) }
  it { is_expected.to have_many(:transactions).dependent(:destroy) }
  it { is_expected.to validate_presence_of(:name) }
  it { is_expected.to validate_presence_of(:bank_slug) }
  it { is_expected.to validate_presence_of(:access_token) }
  it { is_expected.to validate_presence_of(:external_account_id) }

  it 'allows the same bank for different external accounts' do
    user = create(:user)
    create(:account, :monobank, user:, external_account_id: 'mono-a')
    second = build(:account, :monobank, user:, external_account_id: 'mono-b')

    expect(second).to be_valid
  end

  it 'rejects duplicate external account identity for one user and bank' do
    user = create(:user)
    create(:account, :monobank, user:, external_account_id: 'mono-a')
    duplicate = build(:account, :monobank, user:, external_account_id: 'mono-a')

    expect(duplicate).not_to be_valid
    expect(duplicate.errors[:external_account_id]).to include('is already connected')
  end

  it 'rejects null external account ids at the database level' do
    account = build(:account, external_account_id: nil)

    expect {
      account.save!(validate: false)
    }.to raise_error(ActiveRecord::NotNullViolation)
  end

  it 'tracks recently synced and stale accounts' do
    synced = create(:account, :synced)
    stale = create(:account, :stale)

    expect(described_class.recently_synced).to include(synced)
    expect(described_class.needs_sync).to include(stale)
    expect(synced).to be_synced
    expect(stale).not_to be_synced
  end
end
