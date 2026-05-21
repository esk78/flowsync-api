# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Account, type: :model do
  it { is_expected.to belong_to(:user) }
  it { is_expected.to have_many(:transactions).dependent(:destroy) }
  it { is_expected.to validate_presence_of(:name) }
  it { is_expected.to validate_presence_of(:bank_slug) }
  it { is_expected.to validate_presence_of(:access_token) }

  it 'requires unique bank_slug per user' do
    user = create(:user)
    create(:account, :monobank, user:)
    duplicate = build(:account, :monobank, user:)

    expect(duplicate).not_to be_valid
    expect(duplicate.errors[:bank_slug]).to include('is already connected')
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
