# frozen_string_literal: true

class ApplicationController < ActionController::API
  include Devise::Controllers::Helpers
  # Include Devise helpers so current_user is available everywhere
  include ActionController::MimeResponds

  # Global rescue — catches anything not handled lower in the chain
  rescue_from StandardError,            with: :render_internal_error
  rescue_from ActiveRecord::RecordNotFound, with: :render_not_found

  private

  def render_not_found(exception)
    render_error('not_found', exception.message, :not_found)
  end

  def render_internal_error(exception)
    # Log full backtrace in non-production envs for easier debugging
    Rails.logger.error exception.message
    Rails.logger.error exception.backtrace.join("\n") unless Rails.env.production?

    render_error('internal_server_error', 'Something went wrong', :internal_server_error)
  end

  def render_error(title, detail, status)
    render json: {
      errors: [{ status: Rack::Utils.status_code(status).to_s, title:, detail: }]
    }, status:
  end
end
