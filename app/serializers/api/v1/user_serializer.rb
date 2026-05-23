# frozen_string_literal: true

module Api
  module V1
    class UserSerializer
      include JSONAPI::Serializer

      set_type :user

      attributes :full_name,
                 :email,
                 :phone,
                 :plan,
                 :role,
                 :blocked_at,
                 :confirmed_at,
                 :created_at

      # Never expose password_digest or any sensitive fields
      attribute :confirmed do |user|
        user.confirmed_at.present?
      end
    end
  end
end
