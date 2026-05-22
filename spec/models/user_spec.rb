# frozen_string_literal: true

require 'rails_helper'

RSpec.describe User, type: :model do
  it { is_expected.to have_many(:accounts).dependent(:destroy) }
  it { is_expected.to have_many(:transactions).through(:accounts) }
  it { is_expected.to have_one(:subscription).dependent(:destroy) }
  it { is_expected.to validate_presence_of(:full_name) }

  it 'validates phone format' do
    user = build(:user, phone: 'bad')

    expect(user).not_to be_valid
    expect(user.errors[:phone]).to include('is invalid')
  end

  it 'creates a default free subscription' do
    user = create(:user)

    expect(user.subscription).to have_attributes(plan: 'free', status: 'active')
  end

  it 'copies system categories for new users' do
    create(:category, :system, name: 'System Food', icon: 'F')

    user = create(:user)

    expect(user.categories.find_by(name: 'System Food')).to be_present
  end
end
