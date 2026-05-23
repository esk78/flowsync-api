# frozen_string_literal: true

class AddSlugToCategories < ActiveRecord::Migration[7.2]
  class MigrationCategory < ActiveRecord::Base
    self.table_name = 'categories'
  end

  def up
    add_column :categories, :slug, :string

    templates_by_name = MigrationCategory.where(user_id: nil, is_system: true).group_by(&:name)
    MigrationCategory.where(user_id: nil, is_system: true).order(:created_at, :id).each_with_index do |category, index|
      category.update_columns(slug: unique_slug(category.name, category.id, index))
    end

    MigrationCategory.where.not(user_id: nil).where(is_system: true).find_each do |copy|
      template = templates_by_name[copy.name]&.one? ? templates_by_name[copy.name].first : nil
      next copy.update_columns(slug: unique_slug(copy.name, copy.id, 0)) unless template

      copy.update_columns(slug: template.slug, kind: template.kind)
    end

    MigrationCategory.where(slug: nil).find_each do |category|
      category.update_columns(slug: unique_slug(category.name, category.id, 0))
    end

    change_column_null :categories, :slug, false

    add_index :categories, :slug, unique: true, where: 'user_id IS NULL', name: 'index_categories_on_template_slug'
    add_index :categories, %i[user_id slug], unique: true, where: 'user_id IS NOT NULL', name: 'index_categories_on_user_id_and_slug'
  end

  def down
    remove_index :categories, name: 'index_categories_on_user_id_and_slug'
    remove_index :categories, name: 'index_categories_on_template_slug'
    remove_column :categories, :slug
  end

  private

  def unique_slug(name, id, index)
    base = name.to_s.parameterize.presence || 'category'
    suffix = index.zero? ? id.to_s.first(8) : "#{index}-#{id.to_s.first(8)}"

    "#{base}-#{suffix}"
  end
end
