# frozen_string_literal: true

class AiPredictJob < ApplicationJob
  queue_as :low

  retry_on   StandardError,                wait: :polynomially_longer, attempts: 3
  discard_on ActiveRecord::RecordNotFound

  def perform(user_id)
    user = User.find(user_id)
    Ai::CashFlowPredictorService.new(user).call
  end
end
