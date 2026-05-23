# frozen_string_literal: true

module Admin
  class CategoryPolicy < ApplicationPolicy
    def index? = user.admin?
    def create? = user.admin?
    def update? = user.admin?
    def destroy? = user.admin?
    def sync? = user.admin?

    class Scope < ApplicationPolicy::Scope
      def resolve
        raise Pundit::NotAuthorizedError unless user&.admin?

        scope.templates
      end
    end
  end
end
