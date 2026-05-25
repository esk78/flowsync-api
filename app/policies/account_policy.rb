# frozen_string_literal: true

class AccountPolicy < ApplicationPolicy
  def index?   = true  # scope handles the actual filtering
  def show?    = owner?
  def create?  = true  # any authenticated user can add accounts
  def preview? = true
  def update?  = owner?
  def destroy? = owner?
  def sync?    = owner?

  class Scope < ApplicationPolicy::Scope
    # Users see only their own accounts
    def resolve
      scope.where(user_id: user.id)
    end
  end

  private

  def owner?
    record.user_id == user.id
  end
end
