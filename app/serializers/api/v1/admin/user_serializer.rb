# frozen_string_literal: true

module Api
  module V1
    module Admin
      class UserSerializer
        include JSONAPI::Serializer

        set_type :user

        attributes :full_name,
                   :email,
                   :phone,
                   :plan,
                   :role,
                   :blocked_at,
                   :created_at,
                   :updated_at

        attribute(:confirmed) { |user| user.confirmed_at.present? }
      end
    end
  end
end
