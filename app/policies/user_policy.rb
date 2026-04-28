# frozen_string_literal: true

class UserPolicy < ApplicationPolicy
  # Users can only read and update their own profile
  def show?   = user == record
  def update? = user == record
end
