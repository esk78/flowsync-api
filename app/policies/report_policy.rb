# frozen_string_literal: true

class ReportPolicy < ApplicationPolicy
  def index?  = true
  def show?   = owner?
  def create? = owner?

  class Scope < ApplicationPolicy::Scope
    def resolve = scope.where(user_id: user.id)
  end

  private

  def owner? = record.user_id == user.id
end
