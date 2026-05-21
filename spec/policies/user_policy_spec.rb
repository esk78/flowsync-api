# frozen_string_literal: true

require 'rails_helper'

RSpec.describe UserPolicy do
  let(:user) { create(:user) }
  let(:other_user) { create(:user) }

  it 'allows users to view and update themselves' do
    policy = described_class.new(user, user)

    expect(policy).to be_show
    expect(policy).to be_update
  end

  it 'denies other users' do
    policy = described_class.new(user, other_user)

    expect(policy).not_to be_show
    expect(policy).not_to be_update
  end
end
