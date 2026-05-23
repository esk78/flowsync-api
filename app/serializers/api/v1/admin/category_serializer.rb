# frozen_string_literal: true

module Api
  module V1
    module Admin
      class CategorySerializer
        include JSONAPI::Serializer

        set_type :category

        attributes :name,
                   :slug,
                   :icon,
                   :color,
                   :kind,
                   :is_system,
                   :created_at,
                   :updated_at
      end
    end
  end
end
