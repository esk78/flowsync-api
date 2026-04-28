# frozen_string_literal: true

class Category < ApplicationRecord
  # Associations
  belongs_to :user, optional: true  # nil for system-level seed categories
  has_many   :transactions, dependent: :nullify

  # Enums
  enum :kind, { expense: 0, income: 1, transfer: 2 }, default: :expense

  # Validations
  validates :name,  presence: true, length: { maximum: 60 }
  validates :color, format: { with: /\A#[0-9A-Fa-f]{6}\z/, message: 'must be a valid hex color' },
            allow_blank: true

  # A user cannot have two categories with the same name
  validates :name, uniqueness: {
    scope:            :user_id,
    case_sensitive:   false,
    message:          'already exists'
  }

  # Scopes
  scope :system,    -> { where(is_system: true,  user_id: nil) }
  scope :custom,    -> { where(is_system: false) }
  scope :for_user,  ->(user) { where(user_id: [user.id, nil]) }
  scope :by_kind,   ->(kind) { where(kind:) }
  scope :ordered,   -> { order(is_system: :desc, name: :asc) }

  # Returns the seed template rows used when creating a new user
  def self.system_defaults
    system.ordered
  end

  # Human-readable label combining icon and name
  def label
    [icon, name].compact.join(' ')
  end

  # Custom categories can be deleted; system ones cannot
  def deletable?
    !is_system?
  end
end
