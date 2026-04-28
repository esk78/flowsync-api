# frozen_string_literal: true

# Stores revoked JWT tokens so logout actually invalidates them.
# devise-jwt checks this table on every authenticated request.
class JwtDenylist < ApplicationRecord
  include Devise::JWT::RevocationStrategies::Denylist

  self.table_name = 'jwt_denylists'
end
