# frozen_string_literal: true

class AiClient < ApplicationRecord
  encrypts :api_key

  enum :provider, { anthropic: 0, openai: 1, openai_compatible: 2 }

  validates :name, :provider, :model, presence: true
  validates :api_key, presence: true, on: :create
  validates :base_url, presence: true, if: :openai_compatible?
  validates :max_tokens, numericality: { only_integer: true, in: 1..8192 }
  validates :temperature, numericality: { greater_than_or_equal_to: 0.0, less_than_or_equal_to: 2.0 }
  validates :timeout_seconds, numericality: { only_integer: true, in: 1..60 }
  validate :active_requires_enabled
  validate :single_active_client
  validate :normalize_and_validate_base_url

  def self.active_enabled
    where(active: true, enabled: true).first
  end

  def api_key_present
    api_key.present?
  end

  def api_key_mask
    return nil if api_key.blank?
    return "...#{api_key.last(2)}" if api_key.length < 8

    "#{api_key.first(3)}...#{api_key.last(4)}"
  end

  def activate!
    raise ActiveRecord::RecordInvalid, self unless enabled?

    self.class.transaction do
      self.class.lock.to_a
      self.class.where.not(id:).update_all(active: false, updated_at: Time.current)
      update!(active: true)
    end
  end

  private

  def active_requires_enabled
    errors.add(:active, 'requires enabled client') if active? && !enabled?
  end

  def single_active_client
    return unless active?

    duplicate = self.class.where(active: true)
    duplicate = duplicate.where.not(id:) if persisted?
    errors.add(:active, 'client already exists') if duplicate.exists?
  end

  def normalize_and_validate_base_url
    return if base_url.blank?

    self.base_url = Ai::ClientUrlValidator.new(base_url).normalize
  rescue ArgumentError => e
    errors.add(:base_url, e.message)
  end
end
