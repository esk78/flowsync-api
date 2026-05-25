# frozen_string_literal: true

require_dependency Rails.root.join('app/services/bank_accounts/errors').to_s
require_dependency Rails.root.join('app/services/bank_accounts/selection_resolver').to_s

module Api
  module V1
    class AccountsController < BaseController
      before_action :set_account, only: %i[show update destroy sync]

      rescue_from BankAccounts::RateLimitedError, with: :render_bank_rate_limited
      rescue_from BankAccounts::InvalidTokenError, with: :render_invalid_bank_token
      rescue_from BankAccounts::AccountNotFoundError,
                  BankAccounts::ManualAccountInvalidError,
                  BankAccounts::UnsupportedCurrencyError,
                  with: :render_invalid_account_selection
      rescue_from Faraday::TimeoutError, Faraday::ConnectionFailed, with: :render_bank_unavailable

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

      # POST /api/v1/accounts/preview
      def preview
        authorize Account

        render json: preview_service.call
      end

      # POST /api/v1/accounts
      def create
        account = current_user.accounts.build(create_account_attributes)
        authorize account

        if account.save
          # Enqueue initial bank sync immediately after account creation
          enqueue_initial_sync(account)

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

      def preview_service
        case preview_params[:bank_slug]
        when 'monobank'
          BankAccounts::MonobankPreviewService.new(access_token: preview_params[:access_token])
        when 'privatbank'
          BankAccounts::PrivatbankPreviewService.new(access_token: preview_params[:access_token])
        else
          raise BankAccounts::AccountNotFoundError, 'Unsupported bank'
        end
      end

      def create_account_attributes
        safe_params = account_params.to_h.symbolize_keys
        selected = BankAccounts::SelectionResolver.new(
          bank_slug: safe_params[:bank_slug],
          access_token: safe_params[:access_token],
          external_account_id: safe_params[:external_account_id],
          external_account_iban: safe_params[:external_account_iban]
        ).call

        safe_params.slice(:name, :bank_slug, :currency, :access_token).merge(selected)
      end

      def enqueue_initial_sync(account)
        if account.bank_slug == 'monobank'
          BankSyncJob.set(wait: 65.seconds).perform_later(account.id)
        else
          BankSyncJob.perform_later(account.id)
        end
      end

      # Params allowed on account creation (includes sensitive access_token)
      def account_params
        params.require(:account).permit(
          :name,
          :bank_slug,
          :currency,
          :access_token,
          :external_account_id,
          :external_account_iban
        )
      end

      def preview_params
        params.require(:account).permit(:bank_slug, :access_token)
      end

      # Update allows name only — bank_slug and access_token are immutable
      def account_update_params
        params.require(:account).permit(:name)
      end

      def render_bank_rate_limited
        render_error('rate_limited', 'Monobank allows this request once per 60 seconds', :too_many_requests)
      end

      def render_invalid_bank_token
        render_error('invalid_token', 'Bank token is invalid or lacks account access', :unprocessable_content)
      end

      def render_invalid_account_selection
        render_error('account_selection_invalid', 'Selected bank account is invalid', :unprocessable_content)
      end

      def render_bank_unavailable
        render_error('bank_unavailable', 'Bank API is temporarily unavailable. Try again.', :service_unavailable)
      end
    end
  end
end
