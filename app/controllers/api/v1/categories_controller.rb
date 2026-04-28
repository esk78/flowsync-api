# frozen_string_literal: true

module Api
  module V1
    class CategoriesController < BaseController
      before_action :set_category, only: %i[show update destroy]

      # GET /api/v1/categories
      # Returns user's own categories + system categories merged and ordered
      def index
        categories = policy_scope(Category).ordered

        # Optional filter by kind (income | expense | transfer)
        categories = categories.by_kind(params[:kind]) if params[:kind].present?

        render json: Api::V1::CategorySerializer.new(categories).serializable_hash
      end

      # GET /api/v1/categories/:id
      def show
        authorize @category
        render json: Api::V1::CategorySerializer.new(@category).serializable_hash
      end

      # POST /api/v1/categories
      def create
        category = current_user.categories.build(category_params)
        authorize category

        if category.save
          render json: Api::V1::CategorySerializer.new(category).serializable_hash,
                 status: :created
        else
          render_unprocessable(category.errors.messages)
        end
      end

      # PATCH /api/v1/categories/:id
      def update
        authorize @category

        if @category.update(category_params)
          render json: Api::V1::CategorySerializer.new(@category).serializable_hash
        else
          render_unprocessable(@category.errors.messages)
        end
      end

      # DELETE /api/v1/categories/:id
      def destroy
        authorize @category

        unless @category.deletable?
          render_error('forbidden', 'System categories cannot be deleted', :forbidden)
          return
        end

        # Transactions linked to this category become uncategorized (nullify)
        @category.destroy!
        head :no_content
      end

      private

      def set_category
        # Include system categories (user_id: nil) so user can view them
        @category = Category.for_user(current_user).find(params[:id])
      end

      def category_params
        params.require(:category).permit(:name, :icon, :color, :kind)
      end
    end
  end
end
