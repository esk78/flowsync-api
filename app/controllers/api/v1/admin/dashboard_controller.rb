# frozen_string_literal: true

module Api
  module V1
    module Admin
      class DashboardController < BaseController
        def show
          authorize [:admin, :dashboard]

          stats = ::Admin::DashboardStatsService.new.call
          render json: Api::V1::Admin::DashboardSerializer.new(stats).serializable_hash
        end
      end
    end
  end
end
