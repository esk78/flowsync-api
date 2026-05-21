# frozen_string_literal: true

class SubscriptionPolicy < ApplicationPolicy
  def show?    = owner?

  # Any authenticated user can initiate an upgrade
  def upgrade? = owner?

  # Only non-free subscribers can cancel
  def cancel?  = owner? && !record.free?

  class Scope < ApplicationPolicy::Scope
    def resolve = scope.where(user_id: user.id)
  end

  private

  def owner?
    record.user_id == user.id
  end
end
