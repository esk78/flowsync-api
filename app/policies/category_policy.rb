# frozen_string_literal: true

class CategoryPolicy < ApplicationPolicy
  def index?  = true
  def show?   = viewable?
  def create? = true
  def update? = owner?     # system categories cannot be edited
  def destroy? = owner?    # system categories cannot be deleted

  class Scope < ApplicationPolicy::Scope
    # User sees their own categories and all system categories
    def resolve
      scope.for_user(user)
    end
  end

  private

  # System categories are visible to everyone but editable by no one
  def viewable?
    record.is_system? || owner?
  end

  def owner?
    !record.is_system? && record.user_id == user.id
  end
end
