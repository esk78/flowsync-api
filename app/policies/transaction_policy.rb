# frozen_string_literal: true

class TransactionPolicy < ApplicationPolicy
  def index?  = true
  def show?   = owner?
  def update? = owner?

  class Scope < ApplicationPolicy::Scope
    # Return only transactions that belong to the current user's accounts
    def resolve
      scope.joins(:account).where(accounts: { user_id: user.id })
    end
  end

  private

  def owner?
    record.user_id == user.id
  end
end
