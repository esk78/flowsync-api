# frozen_string_literal: true

module Admin
  class SyncSystemCategoriesService
    Result = Struct.new(:created, :updated, keyword_init: true)

    def call
      created = 0
      updated = 0

      Category.transaction do
        templates = Category.templates.order(:kind, :name).to_a
        User.find_each do |user|
          templates.each do |template|
            copy = user.categories.find_or_initialize_by(slug: template.slug, is_system: true)
            copy.assign_attributes(
              name: template.name,
              icon: template.icon,
              color: template.color,
              kind: template.kind
            )

            if copy.changed?
              copy.new_record? ? created += 1 : updated += 1
              copy.save!
            end
          end
        end
      end

      Result.new(created:, updated:)
    end
  end
end
