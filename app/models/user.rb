# frozen_string_literal: true

class User < ApplicationRecord
  extend Devise::Models
  # Devise modules — no :registerable here, handled by custom controller
  devise :database_authenticatable,
         :registerable,
         :recoverable,
         :validatable,
         :jwt_authenticatable,
         jwt_revocation_strategy: JwtDenylist

  # Associations
  has_many :accounts,     dependent: :destroy
  has_many :categories,   dependent: :destroy
  has_many :predictions,  dependent: :destroy
  has_many :reports,      dependent: :destroy
  has_one  :subscription, dependent: :destroy

  # Derived associations through accounts
  has_many :transactions, through: :accounts

  # Validations
  validates :full_name, presence: true, length: { maximum: 100 }
  validates :phone,
            format:     { with: /\A\+?[\d\s\-()]{7,20}\z/, message: 'is invalid' },
            allow_blank: true

  # Enums
  enum :plan, { free: 0, starter: 1, pro: 2 }, default: :free
  enum :role, { user: 0, admin: 1 }, default: :user

  # Callbacks
  after_create :create_default_subscription
  after_create :seed_system_categories

  def blocked?
    blocked_at.present?
  end

  def active_for_authentication?
    super && !blocked?
  end

  def inactive_message
    blocked? ? :invalid : super
  end

  private

  # Every new user gets a free subscription record immediately
  def create_default_subscription
    create_subscription!(plan: :free, status: :active)
  end

  # Copy system categories so every user has the same default set
  def seed_system_categories
    Category.system_defaults.each do |cat|
      categories.create!(
        name: cat.name,
        slug: cat.slug,
        icon: cat.icon,
        color: cat.color,
        kind: cat.kind,
        is_system: true
      )
    end
  end
end
