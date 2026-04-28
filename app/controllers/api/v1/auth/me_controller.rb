# frozen_string_literal: true

module Api
  module V1
    module Auth
      class MeController < BaseController
        # GET /api/v1/auth/me
        def show
          authorize current_user, policy_class: UserPolicy
          render json: { data: Api::V1::UserSerializer.new(current_user).serializable_hash }
        end

        # PATCH /api/v1/auth/me
        def update
          authorize current_user, policy_class: UserPolicy

          if current_user.update(me_params)
            render json: { data: Api::V1::UserSerializer.new(current_user).serializable_hash }
          else
            render_unprocessable(current_user.errors.messages)
          end
        end

        private

        def me_params
          params.require(:user).permit(:full_name, :phone)
        end
      end
    end
  end
end
