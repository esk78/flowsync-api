# frozen_string_literal: true

require_dependency 'ai/errors'

module Api
  module V1
    module Admin
      class AiClientsController < BaseController
        before_action :set_ai_client, only: %i[show update destroy activate test]

        def index
          clients = policy_scope([:admin, AiClient]).order(active: :desc, updated_at: :desc)

          render json: Api::V1::Admin::AiClientSerializer.new(clients).serializable_hash
        end

        def show
          authorize [:admin, @ai_client]

          render json: Api::V1::Admin::AiClientSerializer.new(@ai_client).serializable_hash
        end

        def create
          client = AiClient.new(ai_client_params)
          authorize [:admin, client]

          if client.save
            render json: Api::V1::Admin::AiClientSerializer.new(client).serializable_hash, status: :created
          else
            render_unprocessable(client.errors.messages)
          end
        end

        def update
          authorize [:admin, @ai_client]

          if disabling_active_client?
            render_unprocessable(enabled: ['cannot disable the active AI client'])
            return
          end

          if @ai_client.update(ai_client_params)
            render json: Api::V1::Admin::AiClientSerializer.new(@ai_client).serializable_hash
          else
            render_unprocessable(@ai_client.errors.messages)
          end
        end

        def destroy
          authorize [:admin, @ai_client]

          if @ai_client.active?
            render_unprocessable(active: ['cannot delete the active AI client'])
            return
          end

          @ai_client.destroy!
          head :no_content
        end

        def activate
          authorize [:admin, @ai_client]

          @ai_client.activate!
          render json: Api::V1::Admin::AiClientSerializer.new(@ai_client).serializable_hash
        rescue ActiveRecord::RecordInvalid
          render_unprocessable(active: ['requires enabled client'])
        end

        def test
          authorize [:admin, @ai_client]

          Ai::ProviderDispatcher.new(@ai_client).test
          render json: { meta: { ok: true } }
        rescue Ai::ProviderError => e
          render json: {
            errors: [{ status: '422', title: 'AI provider test failed', detail: e.message }]
          }, status: :unprocessable_content
        end

        private

        def set_ai_client
          @ai_client = AiClient.find(params[:id])
        end

        def ai_client_params
          permitted = params.require(:ai_client).permit(
            :name,
            :provider,
            :model,
            :base_url,
            :api_key,
            :enabled,
            :active,
            :max_tokens,
            :temperature,
            :timeout_seconds
          )
          permitted.delete(:api_key) if action_name == 'update' && permitted[:api_key].blank?
          permitted
        end

        def disabling_active_client?
          @ai_client.active? && ActiveModel::Type::Boolean.new.cast(ai_client_params[:enabled]) == false
        end
      end
    end
  end
end
