# frozen_string_literal: true

module Api
  module V1
    module Auth
      class RegistrationsController < Devise::RegistrationsController
        respond_to :json

        # Skip CSRF and session-based auth — this is a stateless JSON API
        skip_before_action :require_no_authentication

        private

        def sign_up(resource_name, resource)
          sign_in(resource_name, resource, store: false)
        end

        # Only allow safe params for new user sign-up
        def sign_up_params
          params.require(:user).permit(:full_name, :email, :password, :phone)
        end

        # 201 Created with user data and JWT token on successful registration
        def respond_with(resource, _opts = {})
          if resource.persisted?
            render json: {
              data: Api::V1::UserSerializer.new(resource).serializable_hash,
              meta: { token: request.env['warden-jwt_auth.token'] }
            }, status: :created
          else
            render_unprocessable(resource.errors.messages)
          end
        end

        def render_unprocessable(errors)
          render json: {
            errors: errors.map { |field, messages|
              { status: '422', title: 'Unprocessable entity', detail: "#{field} #{messages.join(', ')}" }
            }
          }, status: :unprocessable_content
        end
      end
    end
  end
end
