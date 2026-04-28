# frozen_string_literal: true

# Removes expired JWT tokens from the denylist table so it does not
# grow unbounded — expired tokens can never be valid again.
class CleanupJwtDenylistJob < ApplicationJob
  queue_as :low

  def perform
    deleted = JwtDenylist.where('exp < ?', Time.current).delete_all
    Rails.logger.info "[CleanupJwtDenylistJob] Removed #{deleted} expired tokens"
  end
end
