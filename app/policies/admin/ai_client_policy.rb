# frozen_string_literal: true

module Admin
  class AiClientPolicy < ApplicationPolicy
    def index? = user.admin?
    def show? = user.admin?
    def create? = user.admin?
    def update? = user.admin?
    def destroy? = user.admin?
    def activate? = user.admin?
    def test? = user.admin?

    class Scope < ApplicationPolicy::Scope
      def resolve
        raise Pundit::NotAuthorizedError unless user&.admin?

        scope.all
      end
    end
  end
end
