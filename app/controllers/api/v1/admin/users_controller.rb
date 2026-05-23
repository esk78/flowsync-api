# frozen_string_literal: true

module Api
  module V1
    module Admin
      class UsersController < BaseController
        before_action :set_user, only: %i[show update block unblock]

        def index
          users = policy_scope([:admin, User]).order(created_at: :desc)
          users = users.where('email ILIKE :q OR full_name ILIKE :q', q: "%#{params[:q]}%") if params[:q].present?
          users = users.where(role: params[:role]) if params[:role].present?
          users = users.where(plan: params[:plan]) if params[:plan].present?
          users = filter_blocked(users) if params[:blocked].present?

          paginated = paginate(users)
          render json: Api::V1::Admin::UserSerializer
                         .new(paginated, meta: pagination_meta(paginated))
                         .serializable_hash
        end

        def show
          authorize [:admin, @user]

          render json: Api::V1::Admin::UserSerializer.new(@user).serializable_hash
        end

        def update
          authorize [:admin, @user]

          role = requested_role
          if role_requested? && User.roles.exclude?(role)
            render_unprocessable(role: ['is not included in the list'])
            return
          end

          attributes = user_params
          attributes[:role] = role if role_requested?

          result = ::Admin::UpdateUserService.new(@user, attributes).call
          if result.success?
            render json: Api::V1::Admin::UserSerializer.new(result.user).serializable_hash
          else
            render_unprocessable(result.errors)
          end
        end

        def block
          authorize [:admin, @user]

          if @user.admin? && User.admin.where(blocked_at: nil).where.not(id: @user.id).none?
            render_unprocessable(role: ['cannot block the last active admin'])
            return
          end

          @user.update!(blocked_at: Time.current)
          render json: Api::V1::Admin::UserSerializer.new(@user).serializable_hash
        end

        def unblock
          authorize [:admin, @user]

          @user.update!(blocked_at: nil)
          render json: Api::V1::Admin::UserSerializer.new(@user).serializable_hash
        end

        private

        def set_user
          @user = User.find(params[:id])
        end

        def user_params
          params.require(:user).permit(:full_name, :email, :phone, :plan)
        end

        def role_requested?
          params.require(:user).key?(:role)
        end

        def requested_role
          params.require(:user)[:role].to_s
        end

        def filter_blocked(users)
          params[:blocked] == 'true' ? users.where.not(blocked_at: nil) : users.where(blocked_at: nil)
        end
      end
    end
  end
end
