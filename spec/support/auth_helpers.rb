# frozen_string_literal: true

module AuthHelpers
  # Generate a valid JWT for the given user and return auth headers
  def auth_headers(user)
    token, = Warden::JWTAuth::UserEncoder.new.call(user, :user, nil)
    { 'Authorization' => "Bearer #{token}" }
  end
end
