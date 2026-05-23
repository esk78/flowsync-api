# frozen_string_literal: true

class AddAdminFieldsToUsers < ActiveRecord::Migration[7.2]
  def change
    add_column :users, :role, :integer, null: false, default: 0
    add_column :users, :blocked_at, :datetime

    add_index :users, :role
    add_index :users, :blocked_at
  end
end
