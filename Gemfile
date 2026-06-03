# frozen_string_literal: true

source 'https://rubygems.org'

ruby '~> 3.3.0'

# Core framework
gem 'rails', '~> 8.1'
gem 'bootsnap', require: false
gem 'pg', '~> 1.5'
gem 'puma', '~> 8.0'

# Authentication
gem 'devise', '~> 5.0'
gem 'devise-jwt', '~> 0.12'
gem 'jwt', '>= 3.2.0'

# Authorization
gem 'pundit',          '~> 2.3'

# Serialization
gem 'jsonapi-serializer', '~> 2.2'

# Report rendering
gem 'csv'
gem 'prawn', '~> 2.5'
gem 'prawn-table', '~> 0.2'

# Background jobs
gem 'connection_pool', '~> 3.0'
gem 'sidekiq',         '~> 8.1'
gem 'sidekiq-scheduler', '~> 6.0'

# Pagination
gem 'kaminari',        '~> 1.2'

# CORS
gem 'rack-cors',       '~> 3.0'

# HTTP client for bank API calls
gem 'faraday',         '~> 2.14'
gem 'faraday-retry',   '~> 2.2'

# Environment variables
gem 'dotenv-rails',    '~> 3.1'

# Monitoring
gem 'sentry-ruby',     '~> 5.20'
gem 'sentry-rails',    '~> 5.20'
gem 'sentry-sidekiq',  '~> 5.20'

group :development, :test do
  gem 'rspec-rails',    '~> 8.0'
  gem 'factory_bot_rails', '~> 6.4'
  gem 'faker',          '~> 3.3'
  gem 'shoulda-matchers', '~> 7.0'
  gem 'database_cleaner-active_record', '~> 2.1'
  gem 'rubocop-rails-omakase', require: false
  gem 'rubocop-rspec',   require: false
  gem 'brakeman', require: false
  gem 'bundler-audit', require: false
end

group :test do
  gem 'rspec_junit_formatter'
end

group :development do
  gem 'annotate'        # adds schema comments to model files
  gem 'bullet'          # detects N+1 queries
end
