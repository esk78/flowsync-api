# frozen_string_literal: true

module Admin
  class DashboardStatsService
    def call
      {
        total_users: User.count,
        active_users: User.where(blocked_at: nil).count,
        blocked_users: User.where.not(blocked_at: nil).count,
        connected_accounts: Account.count,
        accounts_needing_sync: Account.needs_sync.count,
        uncategorized_transactions: Transaction.uncategorized.count,
        active_ai_client: AiClient.active_enabled
      }
    end
  end
end
