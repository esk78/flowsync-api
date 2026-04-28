# frozen_string_literal: true

class CreateTransactions < ActiveRecord::Migration[7.2]
  def change
    create_table :transactions, id: :uuid do |t|
      t.references :account,  null: false, foreign_key: true, type: :uuid
      t.references :category, null: true,  foreign_key: true, type: :uuid

      # Amount is signed: negative = expense, positive = income
      t.decimal :amount,      null: false, precision: 15, scale: 2

      t.integer :currency,    null: false, default: 0
      t.integer :direction,   null: false, default: 1
      t.integer :status,      null: false, default: 1

      t.string  :description
      t.date    :occurred_on, null: false

      # Bank's own transaction ID — used to prevent duplicate imports
      t.string  :external_id

      # Raw payload from bank API stored for debugging and reprocessing
      t.jsonb   :raw_data,    default: {}

      t.timestamps null: false
    end

    # Primary query pattern: all transactions for an account sorted by date
    add_index :transactions, %i[account_id occurred_on]

    # Prevent duplicate bank transactions per account
    add_index :transactions, %i[account_id external_id],
              unique: true,
              where:  'external_id IS NOT NULL',
              name:   'index_transactions_on_account_id_and_external_id'

    # Used by CashFlowPredictorService to scan recent confirmed transactions
    add_index :transactions, %i[account_id direction status occurred_on],
              name: 'index_transactions_on_account_direction_status_date'
  end
end
