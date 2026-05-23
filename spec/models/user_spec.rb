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

  describe 'admin role and blocking' do
    it { is_expected.to define_enum_for(:role).with_values(user: 0, admin: 1).backed_by_column_of_type(:integer) }

    it 'defaults to user role' do
      expect(create(:user)).to be_user
    end

    it 'reports blocked state from blocked_at' do
      user = build(:user, blocked_at: Time.current)

      expect(user).to be_blocked
    end

    it 'keeps Devise authentication active for unblocked users' do
      expect(build(:user)).to be_active_for_authentication
    end

    it 'makes blocked users inactive for Devise login' do
      expect(build(:user, blocked_at: Time.current)).not_to be_active_for_authentication
    end
  end
end
