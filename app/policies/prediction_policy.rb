# frozen_string_literal: true

class PredictionPolicy < ApplicationPolicy
  def index?    = true
  def show?     = owner?
  def latest?   = true
  def generate? = true  # plan gate is handled in the controller filter

  class Scope < ApplicationPolicy::Scope
    def resolve = scope.where(user_id: user.id)
  end

  private

  def owner? = record.user_id == user.id
end
