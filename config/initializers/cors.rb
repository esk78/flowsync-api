# frozen_string_literal: true

# CORS configuration will work only after FRONTEND_URL is properly set
# Uncomment when ready:
=begin
Rails.application.config.middleware.insert_before 0, Rack::Cors do
  allow do
    origins ENV.fetch('FRONTEND_URL', 'http://localhost:5173')

    resource '*',
             headers:     :any,
             methods:     %i[get post patch put delete options head],
             expose:      ['Authorization'],
             credentials: true
  end
end
=end
