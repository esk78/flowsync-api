# frozen_string_literal: true

module Api
  module V1
    module Auth
      class SessionsController < Devise::SessionsController
        respond_to :json

        # Skip Devise's default HTML response handling
        skip_before_action :verify_signed_out_user

        private

        # Called after successful login — respond with user + JWT in meta
        def respond_with(resource, _opts = {})
          render json: {
            data: Api::V1::UserSerializer.new(resource).serializable_hash,
            meta: { token: request.env['warden-jwt_auth.token'] }
          }, status: :ok
        end

        # Called after logout — return 204 No Content
        def respond_to_on_destroy(non_navigational_status: :no_content)
          head non_navigational_status
        end
      end
    end
  end
end
