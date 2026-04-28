# frozen_string_literal: true

class CreateCategories < ActiveRecord::Migration[7.2]
  def change
    create_table :categories, id: :uuid do |t|
      # Nullable — system categories have no owner
      t.references :user, foreign_key: true, type: :uuid, null: true

      t.string  :name,      null: false
      t.string  :icon
      t.string  :color
      t.integer :kind,      null: false, default: 0
      t.boolean :is_system, null: false, default: false

      t.timestamps null: false
    end

    # Enforce case-insensitive unique name per user at DB level
    add_index :categories, 'lower(name), user_id',
              unique: true,
              name:   'index_categories_on_lower_name_and_user_id'

    # Fast lookup of system categories when seeding new users
    add_index :categories, :is_system
  end
end
