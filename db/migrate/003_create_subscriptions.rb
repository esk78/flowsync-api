# frozen_string_literal: true

class CreateSubscriptions < ActiveRecord::Migration[7.2]
  def change
    create_table :subscriptions, id: :uuid do |t|
      t.references :user, null: false, foreign_key: true, type: :uuid, index: { unique: true }

      t.integer  :plan,                null: false, default: 0
      t.integer  :status,              null: false, default: 0
      t.datetime :current_period_end
      t.boolean  :cancel_at_period_end, null: false, default: false

      # LiqPay order/token reference for webhook matching
      t.string   :liqpay_order_id

      t.timestamps null: false
    end

    add_index :subscriptions, :liqpay_order_id
  end
end
