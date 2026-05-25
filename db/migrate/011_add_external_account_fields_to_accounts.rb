# frozen_string_literal: true

class AddExternalAccountFieldsToAccounts < ActiveRecord::Migration[7.2]
  def up
    add_column :accounts, :external_account_id, :string
    add_column :accounts, :external_account_label, :string
    add_column :accounts, :external_account_mask, :string
    add_column :accounts, :external_account_iban, :string
    add_column :accounts, :external_account_owner, :string

    execute <<~SQL.squish
      UPDATE accounts
      SET external_account_id = 'legacy:' || bank_slug || ':' || id::text
      WHERE external_account_id IS NULL
    SQL

    change_column_null :accounts, :external_account_id, false
    remove_index :accounts, name: :index_accounts_on_user_id_and_bank_slug
    add_index :accounts,
              %i[user_id bank_slug external_account_id],
              unique: true,
              name: :index_accounts_on_user_bank_external_account
  end

  def down
    remove_index :accounts, name: :index_accounts_on_user_bank_external_account
    add_index :accounts, %i[user_id bank_slug], unique: true
    remove_column :accounts, :external_account_owner
    remove_column :accounts, :external_account_iban
    remove_column :accounts, :external_account_mask
    remove_column :accounts, :external_account_label
    remove_column :accounts, :external_account_id
  end
end
