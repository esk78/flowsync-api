# frozen_string_literal: true

FactoryBot.define do
  factory :ai_client do
    name { 'Anthropic Production' }
    provider { :anthropic }
    model { 'claude-sonnet-4-20250514' }
    api_key { 'sk-test-123456789' }
    enabled { true }
    active { false }
    max_tokens { 1024 }
    temperature { 0.2 }
    timeout_seconds { 30 }
  end
end
