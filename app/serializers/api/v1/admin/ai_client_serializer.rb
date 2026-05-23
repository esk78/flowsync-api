# frozen_string_literal: true

module Api
  module V1
    module Admin
      class AiClientSerializer
        include JSONAPI::Serializer

        set_type :ai_client

        attributes :name,
                   :provider,
                   :model,
                   :base_url,
                   :enabled,
                   :active,
                   :max_tokens,
                   :temperature,
                   :timeout_seconds,
                   :api_key_present,
                   :api_key_mask,
                   :created_at,
                   :updated_at
      end
    end
  end
end
