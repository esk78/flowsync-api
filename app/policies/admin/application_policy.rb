# frozen_string_literal: true

module Admin
  class ApplicationPolicy < ::ApplicationPolicy
    def initialize(user, record)
      super
      raise Pundit::NotAuthorizedError unless user&.admin?
    end

    class Scope < ::ApplicationPolicy::Scope
      def resolve
        raise Pundit::NotAuthorizedError unless user&.admin?

        scope.all
      end
    end
  end
end
