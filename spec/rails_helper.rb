# frozen_string_literal: true

require 'spec_helper'
ENV['RAILS_ENV'] ||= 'test'

require_relative '../config/environment'
require 'rspec/rails'
require 'support/factory_bot'
require 'support/auth_helpers'
require 'support/json_helpers'
require 'support/shoulda_matchers'
require 'support/database_cleaner'

RSpec.configure do |config|
  config.use_transactional_fixtures = false
  config.infer_spec_type_from_file_location!
  config.filter_rails_from_backtrace!

  config.include AuthHelpers
  config.include JsonHelpers
end
