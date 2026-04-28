# frozen_string_literal: true

class Account < ApplicationRecord
  # Associations
  belongs_to :user
  has_many   :transactions, dependent: :destroy

  # Encrypt access_token at rest — never store plain bank credentials
  encrypts :access_token

  # Enums
  SUPPORTED_BANKS = %w[monobank privatbank].freeze

  enum :currency, { UAH: 0, USD: 1, EUR: 2 }, default: :UAH

  # Validations
  validates :name,         presence: true, length: { maximum: 80 }
  validates :bank_slug,    presence: true, inclusion: { in: SUPPORTED_BANKS }
  validates :access_token, presence: true
  validates :balance,      numericality: true

  # A user cannot connect the same bank account twice
  validates :bank_slug, uniqueness: {
    scope:   :user_id,
    message: 'is already connected'
  }

  # Scopes
  scope :recently_synced, -> { where('synced_at > ?', 1.hour.ago) }
  scope :needs_sync,      -> { where('synced_at IS NULL OR synced_at < ?', 1.hour.ago) }

  # Returns true when the last sync happened within the last hour
  def synced?
    synced_at? && synced_at > 1.hour.ago
  end
end
