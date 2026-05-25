# frozen_string_literal: true

module Api
  module V1
    class AccountSerializer
      include JSONAPI::Serializer

      set_type :account

      attributes :name,
                 :bank_slug,
                 :currency,
                 :balance,
                 :synced_at,
                 :created_at,
                 :external_account_label,
                 :external_account_mask,
                 :external_account_owner

      # Never expose access_token — it's a sensitive bank credential
      attribute :sync_status do |account|
        account.synced_at? ? 'synced' : 'pending'
      end

      belongs_to :user
    end
  end
end
