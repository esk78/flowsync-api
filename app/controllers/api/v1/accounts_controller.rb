# frozen_string_literal: true

module Api
  module V1
    class AccountsController < BaseController
      before_action :set_account, only: %i[show update destroy sync]

      # GET /api/v1/accounts
      def index
        accounts = policy_scope(Account).order(created_at: :desc)
        render json: Api::V1::AccountSerializer.new(accounts).serializable_hash
      end

      # GET /api/v1/accounts/:id
      def show
        authorize @account
        render json: Api::V1::AccountSerializer.new(@account).serializable_hash
      end

      # POST /api/v1/accounts
      def create
        account = current_user.accounts.build(account_params)
        authorize account

        if account.save
          # Enqueue initial bank sync immediately after account creation
          BankSyncJob.perform_later(account.id)

          render json: {
            data: Api::V1::AccountSerializer.new(account).serializable_hash[:data],
            meta: { sync_queued: true }
          }, status: :created
        else
          render_unprocessable(account.errors.messages)
        end
      end

      # PATCH /api/v1/accounts/:id
      def update
        authorize @account

        if @account.update(account_update_params)
          render json: Api::V1::AccountSerializer.new(@account).serializable_hash
        else
          render_unprocessable(@account.errors.messages)
        end
      end

      # DELETE /api/v1/accounts/:id
      def destroy
        authorize @account
        @account.destroy!
        head :no_content
      end

      # POST /api/v1/accounts/:id/sync
      def sync
        authorize @account, :sync?

        job_id = BankSyncJob.perform_later(@account.id).job_id

        render json: {
          meta: {
            status:  'queued',
            job_id:,
            message: 'Sync has been queued'
          }
        }, status: :accepted
      end

      private

      def set_account
        # Scope to current_user prevents accessing other users' accounts
        @account = current_user.accounts.find(params[:id])
      end

      # Params allowed on account creation (includes sensitive access_token)
      def account_params
        params.require(:account).permit(
          :name,
          :bank_slug,
          :currency,
          :access_token
        )
      end

      # Update allows name only — bank_slug and access_token are immutable
      def account_update_params
        params.require(:account).permit(:name)
      end
    end
  end
end
