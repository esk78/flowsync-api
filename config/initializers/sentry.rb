# frozen_string_literal: true

# Sentry monitoring - only load if Sentry is configured
# For production, set SENTRY_DSN environment variable
if ENV.fetch('SENTRY_DSN', nil)&.present?
  require 'sentry-ruby'

  Sentry.init do |config|
    config.dsn = ENV.fetch('SENTRY_DSN')

    config.breadcrumbs_logger = [:active_support_logger, :http_logger]

    config.enabled_environments = %w[staging production]

    config.traces_sample_rate = 0.2
  end
end
