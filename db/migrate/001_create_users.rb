# frozen_string_literal: true

class CreateUsers < ActiveRecord::Migration[7.2]
  def change
    enable_extension 'pgcrypto'
    create_table :users, id: :uuid do |t|
      # Devise core fields
      t.string  :email,              null: false, default: ''
      t.string  :encrypted_password, null: false, default: ''

      # Devise recoverable
      t.string   :reset_password_token
      t.datetime :reset_password_sent_at

      # Profile fields
      t.string  :full_name, null: false
      t.string  :phone
      t.integer :plan,      null: false, default: 0

      # Devise confirmable
      t.datetime :confirmed_at

      t.timestamps null: false
    end

    add_index :users, :email,                unique: true
    add_index :users, :reset_password_token, unique: true

    # JWT revocation table — checked on every authenticated request
    create_table :jwt_denylists, id: :uuid do |t|
      t.string   :jti,        null: false
      t.datetime :exp,        null: false
      t.timestamps null: false
    end

    # jti lookup happens on every request — must be fast
    add_index :jwt_denylists, :jti
    add_index :jwt_denylists, :exp
  end
end
