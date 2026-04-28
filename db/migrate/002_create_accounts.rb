# frozen_string_literal: true

class CreateAccounts < ActiveRecord::Migration[7.2]
  def change
    create_table :accounts, id: :uuid do |t|
      t.references :user,   null: false, foreign_key: true, type: :uuid

      t.string  :name,         null: false
      t.string  :bank_slug,    null: false
      t.integer :currency,     null: false, default: 0
      t.decimal :balance,      null: false, default: 0, precision: 15, scale: 2

      # Encrypted — Rails 7 ActiveRecord Encryption stores ciphertext here
      t.text    :access_token,  null: false

      t.datetime :synced_at
      t.timestamps null: false
    end

    # Enforce one bank per user at the database level
    add_index :accounts, %i[user_id bank_slug], unique: true
  end
end
