# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Category, type: :model do
  it { is_expected.to belong_to(:user).optional }
  it { is_expected.to have_many(:transactions).dependent(:nullify) }
  it { is_expected.to validate_presence_of(:name) }

  it 'validates hex colors' do
    category = build(:category, color: 'green')

    expect(category).not_to be_valid
    expect(category.errors[:color]).to include('must be a valid hex color')
  end

  it 'requires unique names per user case-insensitively' do
    user = create(:user, :without_callbacks)
    create(:category, user:, name: 'Food')
    duplicate = build(:category, user:, name: 'food')

    expect(duplicate).not_to be_valid
  end

  it 'scopes categories for a user and exposes label/deletable helpers' do
    user = create(:user, :without_callbacks)
    own = create(:category, user:, name: 'Food', icon: 'F')
    system = create(:category, :system)
    create(:category)

    expect(described_class.for_user(user)).to contain_exactly(own, system)
    expect(own.label).to eq('F Food')
    expect(own).to be_deletable
    expect(system).not_to be_deletable
  end
end
