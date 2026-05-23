# frozen_string_literal: true

module Admin
  class UserPolicy < ApplicationPolicy
    def index? = user.admin?
    def show? = user.admin?
    def update? = user.admin?
    def block? = user.admin?
    def unblock? = user.admin?

    class Scope < ApplicationPolicy::Scope
      def resolve
        raise Pundit::NotAuthorizedError unless user&.admin?

        scope.all
      end
    end
  end
end
