# frozen_string_literal: true

module Admin
  class UpdateUserService
    Result = Struct.new(:success?, :user, :errors, keyword_init: true)

    def initialize(user, attributes)
      @user = user
      @attributes = attributes.to_h.symbolize_keys
    end

    def call
      return failure(role: ['cannot demote the last active admin']) if demoting_last_active_admin?

      User.transaction do
        @user.assign_attributes(profile_attributes)
        sync_subscription_plan! if @attributes.key?(:plan)
        @user.save!
      end

      Result.new(success?: true, user: @user, errors: {})
    rescue ActiveRecord::RecordInvalid => e
      failure(e.record.errors.messages)
    end

    private

    def profile_attributes
      @attributes.slice(:full_name, :email, :phone, :plan, :role)
    end

    def sync_subscription_plan!
      @user.association(:subscription).reset if @user.subscription&.destroyed?
      subscription = @user.subscription || @user.build_subscription(status: :active)
      subscription.plan = @attributes[:plan]
      subscription.status = :active if subscription.new_record?
      subscription.save!
    end

    def demoting_last_active_admin?
      @user.admin? &&
        @attributes[:role] == 'user' &&
        User.admin.where(blocked_at: nil).where.not(id: @user.id).none?
    end

    def failure(errors)
      Result.new(success?: false, user: @user, errors:)
    end
  end
end
