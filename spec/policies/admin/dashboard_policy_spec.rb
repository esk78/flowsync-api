# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Admin::DashboardPolicy do
  it 'allows admins to view the dashboard' do
    policy = described_class.new(create(:user, :admin), :dashboard)

    expect(policy).to be_show
  end

  it 'denies non-admin users before evaluating actions' do
    expect {
      described_class.new(create(:user), :dashboard)
    }.to raise_error(Pundit::NotAuthorizedError)
  end
end
