# frozen_string_literal: true

class SubscriptionPolicy < ApplicationPolicy
  def show?    = owner?
  def upgrade? = owner?
  def cancel?  = owner? && !record.free?

  private

  def owner?
    record.user_id == user.id
  end
end
