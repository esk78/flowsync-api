# frozen_string_literal: true

module Api
  module V1
    module Admin
      class DashboardSerializer
        include JSONAPI::Serializer

        set_id { 'dashboard' }
        set_type :admin_dashboard

        attribute :total_users do |stats|
          stats[:total_users]
        end

        attribute :active_users do |stats|
          stats[:active_users]
        end

        attribute :blocked_users do |stats|
          stats[:blocked_users]
        end

        attribute :connected_accounts do |stats|
          stats[:connected_accounts]
        end

        attribute :accounts_needing_sync do |stats|
          stats[:accounts_needing_sync]
        end

        attribute :uncategorized_transactions do |stats|
          stats[:uncategorized_transactions]
        end

        attribute :active_ai_client do |stats|
          client = stats[:active_ai_client]
          next nil if client.blank?

          {
            id: client.id.to_s,
            name: client.name,
            provider: client.provider,
            model: client.model,
            enabled: client.enabled
          }
        end
      end
    end
  end
end
