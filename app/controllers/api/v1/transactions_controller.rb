# frozen_string_literal: true

module Api
  module V1
    class TransactionsController < BaseController
      before_action :set_transaction, only: %i[show update]

      # GET /api/v1/transactions
      def index
        transactions = policy_scope(Transaction)
                         .then { |r| apply_filters(r) }
                         .then { |r| apply_sorting(r) }

        paginated = paginate(transactions)

        render json: Api::V1::TransactionSerializer
                       .new(paginated, meta: pagination_meta(paginated))
                       .serializable_hash
      end

      # GET /api/v1/transactions/:id
      def show
        authorize @transaction
        render json: Api::V1::TransactionSerializer.new(@transaction).serializable_hash
      end

      # PATCH /api/v1/transactions/:id
      def update
        authorize @transaction

        if @transaction.update(transaction_update_params)
          render json: Api::V1::TransactionSerializer.new(@transaction).serializable_hash
        else
          render_unprocessable(@transaction.errors.messages)
        end
      end

      private

      def set_transaction
        # Scope through user's accounts to prevent IDOR
        @transaction = Transaction
                         .joins(:account)
                         .where(accounts: { user_id: current_user.id })
                         .find(params[:id])
      end

      # Only category and description are user-editable —
      # amount, direction and occurred_on come from the bank and are immutable
      def transaction_update_params
        permitted = params.require(:transaction).permit(:category_id, :description)
        permitted[:category_id] = permitted_category_id(permitted[:category_id]) if permitted.key?(:category_id)
        permitted
      end

      def permitted_category_id(category_id)
        return nil if category_id.blank?

        Category.for_user(current_user).find(category_id).id
      end

      # Build a filtered relation from optional query params
      def apply_filters(relation)
        relation = relation.where(account_id: params[:account_id]) if params[:account_id].present?
        relation = relation.where(category_id: params[:category_id]) if params[:category_id].present?
        relation = relation.where(direction: params[:direction]) if params[:direction].present?
        relation = relation.where(status: params[:status]) if params[:status].present?
        relation = relation.uncategorized if params[:uncategorized] == 'true'
        relation = relation.for_period(params[:date_from], params[:date_to]) if date_range_present?
        relation
      end

      def apply_sorting(relation)
        allowed_columns = %w[occurred_on amount created_at]
        column    = allowed_columns.include?(params[:sort_by]) ? params[:sort_by] : 'occurred_on'
        direction = params[:sort_dir] == 'asc' ? 'asc' : 'desc'

        relation.order(column => direction)
      end

      def date_range_present?
        params[:date_from].present? && params[:date_to].present?
      end
    end
  end
end
