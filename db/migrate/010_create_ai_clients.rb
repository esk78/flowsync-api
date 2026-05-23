# frozen_string_literal: true

class CreateAiClients < ActiveRecord::Migration[7.2]
  def change
    create_table :ai_clients, id: :uuid do |t|
      t.string :name, null: false
      t.integer :provider, null: false
      t.string :model, null: false
      t.string :base_url
      t.text :api_key, null: false
      t.boolean :enabled, null: false, default: true
      t.boolean :active, null: false, default: false
      t.integer :max_tokens, null: false, default: 1024
      t.decimal :temperature, precision: 3, scale: 2, null: false, default: 0.2
      t.integer :timeout_seconds, null: false, default: 30
      t.timestamps

      t.check_constraint 'NOT (active = TRUE AND enabled = FALSE)', name: 'ai_clients_active_requires_enabled'
    end

    add_index :ai_clients, :provider
    add_index :ai_clients, :active, unique: true, where: 'active = TRUE', name: 'index_ai_clients_on_single_active'
  end
end
