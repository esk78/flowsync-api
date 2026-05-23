# frozen_string_literal: true

module Api
  module V1
    class CategorySerializer
      include JSONAPI::Serializer

      set_type :category

      attributes :name, :slug, :icon, :color, :kind, :is_system, :created_at

      # Tell the frontend whether this category can be modified or removed
      attribute :deletable do |category|
        category.deletable?
      end

      attribute :label do |category|
        category.label
      end

      belongs_to :user, if: ->(cat, _params) { cat.user_id.present? }
    end
  end
end
