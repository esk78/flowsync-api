# frozen_string_literal: true

class CreatePredictions < ActiveRecord::Migration[7.2]
  def change
    create_table :predictions, id: :uuid do |t|
      t.references :user, null: false, foreign_key: true, type: :uuid

      t.date    :predicted_for,    null: false
      t.decimal :projected_balance, precision: 15, scale: 2
      t.decimal :risk_score,        precision: 4,  scale: 3
      t.integer :status,            null: false, default: 3

      # Structured explanation of why the risk score was calculated
      t.jsonb   :factors, null: false, default: []

      t.timestamps null: false
    end

    # Fetch latest prediction per user efficiently
    add_index :predictions, %i[user_id created_at]
    add_index :predictions, %i[user_id predicted_for]
  end
end
