# frozen_string_literal: true

require_dependency 'ai/errors'

class AiPredictJob < ApplicationJob
  queue_as :low

  retry_on Ai::RetryableProviderError, wait: :polynomially_longer, attempts: 3
  discard_on ActiveRecord::RecordNotFound
  discard_on Ai::NonRetryableProviderError

  def perform(user_id)
    user = User.find(user_id)
    return if user.blocked?

    Ai::CashFlowPredictorService.new(user).call
  end
end
