# frozen_string_literal: true

class ApplicationPolicy
  attr_reader :user, :record

  def initialize(user, record)
    @user   = user
    @record = record
  end

  # Deny everything by default — each policy must explicitly allow actions
  def index?  = false
  def show?   = false
  def create? = false
  def update? = false
  def destroy? = false

  class Scope
    def initialize(user, scope)
      @user  = user
      @scope = scope
    end

    # Subclasses must implement this — no default scope leak
    def resolve
      raise NotImplementedError, "#{self.class} must define #resolve"
    end

    private

    attr_reader :user, :scope
  end
end
