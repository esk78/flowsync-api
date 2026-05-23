# frozen_string_literal: true

module Api
  module V1
    module Admin
      class CategoriesController < BaseController
        before_action :set_category, only: %i[update destroy]

        def index
          categories = policy_scope([:admin, Category]).order(:kind, :name)

          render json: Api::V1::Admin::CategorySerializer.new(categories).serializable_hash
        end

        def create
          category = Category.new(category_params.merge(user: nil, is_system: true))
          authorize [:admin, category]

          if category.save
            render json: Api::V1::Admin::CategorySerializer.new(category).serializable_hash, status: :created
          else
            render_unprocessable(category.errors.messages)
          end
        end

        def update
          authorize [:admin, @category]

          if @category.update(category_params)
            render json: Api::V1::Admin::CategorySerializer.new(@category).serializable_hash
          else
            render_unprocessable(@category.errors.messages)
          end
        end

        def destroy
          authorize [:admin, @category]

          if Category.where.not(user_id: nil).where(is_system: true, slug: @category.slug).exists?
            render_unprocessable(base: ['template has synced user copies; keep the template'])
            return
          end

          @category.destroy!
          head :no_content
        end

        def sync
          authorize [:admin, Category]

          result = ::Admin::SyncSystemCategoriesService.new.call
          render json: { meta: { created: result.created, updated: result.updated } }
        end

        private

        def set_category
          @category = Category.templates.find(params[:id])
        end

        def category_params
          params.require(:category).permit(:name, :slug, :icon, :color, :kind)
        end
      end
    end
  end
end
