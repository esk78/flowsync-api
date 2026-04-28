# frozen_string_literal: true

module Api
  module V1
    class TransactionSerializer
      include JSONAPI::Serializer

      set_type :transaction

      attributes :amount,
                 :currency,
                 :direction,
                 :status,
                 :description,
                 :occurred_on,
                 :created_at

      # Expose absolute amount for display — sign is already in direction
      attribute :amount_abs do |txn|
        txn.amount.abs
      end

      # Expose whether transaction has been categorized
      attribute :categorized do |txn|
        txn.category_id.present?
      end

      belongs_to :account
      belongs_to :category, if: ->(txn, _params) { txn.category_id.present? }
    end
  end
end
