# frozen_string_literal: true

require 'rails_helper'

RSpec.describe CleanupJwtDenylistJob, type: :job do
  it 'deletes expired JWT denylist records and keeps future records' do
    expired = JwtDenylist.create!(jti: SecureRandom.uuid, exp: 1.day.ago)
    future = JwtDenylist.create!(jti: SecureRandom.uuid, exp: 1.day.from_now)

    described_class.perform_now

    expect(JwtDenylist.exists?(expired.id)).to be(false)
    expect(JwtDenylist.exists?(future.id)).to be(true)
  end
end
