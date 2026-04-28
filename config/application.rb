# frozen_string_literal: true

require_relative 'boot'
require 'rails/all'

Bundler.require(*Rails.groups)

module FlowsyncApi
  class Application < Rails::Application
    config.load_defaults 7.2

    config.api_only = true

    config.generators do |g|
      g.orm :active_record, primary_key_type: :uuid
    end

    config.autoload_lib(ignore: %w[assets tasks])

    config.time_zone = 'Kyiv'
    config.active_record.default_timezone = :utc

    config.active_job.queue_adapter = :sidekiq

    config.log_tags = [ :request_id ]
  end
end
