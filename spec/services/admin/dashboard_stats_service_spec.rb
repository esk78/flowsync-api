# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Admin::DashboardStatsService do
  describe '#call' do
    it 'returns operational counts and the active enabled AI client' do
      active_user = create(:user)
      blocked_user = create(:user, :blocked)
      synced_account = create(:account, :synced, user: active_user)
      stale_account = create(:account, :needs_sync, user: blocked_user)
      category = create(:category, user: active_user)
      active_client = create(:ai_client, active: true, enabled: true, name: 'Production OpenAI', provider: :openai, model: 'gpt-4.1-mini')
      create(:ai_client, active: false, enabled: true)

      create(:transaction, account: synced_account, category:)
      create(:transaction, account: synced_account, category: nil)
      create(:transaction, account: stale_account, category: nil)

      result = described_class.new.call

      expect(result).to include(
        total_users: 2,
        active_users: 1,
        blocked_users: 1,
        connected_accounts: 2,
        accounts_needing_sync: 1,
        uncategorized_transactions: 2,
        active_ai_client: active_client
      )
    end

    it 'returns nil active AI client when no enabled client is active' do
      create(:ai_client, active: false, enabled: true)

      expect(described_class.new.call[:active_ai_client]).to be_nil
    end
  end
end
