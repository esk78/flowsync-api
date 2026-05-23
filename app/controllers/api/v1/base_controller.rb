# frozen_string_literal: true

module Api
  module V1
    class BaseController < ApplicationController
      include Devise::Controllers::Helpers
      include Pundit::Authorization

      prepend_before_action :reject_blocked_jwt_user!
      before_action :authenticate_user!
      before_action :reject_blocked_user!

      # Pundit: rescue unauthorized access and return 403
      rescue_from Pundit::NotAuthorizedError, with: :render_forbidden

      # Pundit: always verify that a policy was called in each action
      after_action :verify_authorized,     unless: -> { action_name == 'index' }
      after_action :verify_policy_scoped,  if:     -> { action_name == 'index' }

      private

      # Returns the currently authenticated user via Devise JWT
      def current_user
        super
      end

      # Paginate any ActiveRecord relation using page/per_page params
      def paginate(relation)
        page     = (params[:page]     || 1).to_i.clamp(1, Float::INFINITY)
        per_page = (params[:per_page] || 20).to_i.clamp(1, 100)

        relation.page(page).per(per_page)
      end

      # Build consistent pagination meta for collection responses
      def pagination_meta(collection)
        {
          total:       collection.total_count,
          page:        collection.current_page,
          per_page:    collection.limit_value,
          total_pages: collection.total_pages
        }
      end

      def render_forbidden
        render_error('forbidden', 'You are not authorized to perform this action', :forbidden)
      end

      def render_unprocessable(errors)
        render json: {
          errors: errors.map { |field, messages|
            { status: '422', title: 'Unprocessable entity', detail: "#{field} #{messages.join(', ')}" }
          }
        }, status: :unprocessable_content
      end

      def reject_blocked_user!
        return unless current_user&.blocked?

        render_error('forbidden', 'Your account is blocked', :forbidden)
      end

      def reject_blocked_jwt_user!
        token = Warden::JWTAuth::HeaderParser.from_env(request.env)
        return if token.blank?

        user = Warden::JWTAuth::UserDecoder.new.call(token, :user, nil)
        return unless user&.blocked?

        render_error('forbidden', 'Your account is blocked', :forbidden)
      rescue JWT::DecodeError, Warden::JWTAuth::Errors::RevokedToken, Warden::JWTAuth::Errors::NilUser,
             Warden::JWTAuth::Errors::WrongScope, Warden::JWTAuth::Errors::WrongAud
        nil
      end
    end
  end
end
