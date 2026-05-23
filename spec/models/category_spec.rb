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

  describe 'slug' do
    it 'requires a nonblank slug' do
      category = build(:category, slug: '')

      expect(category).not_to be_valid
      expect(category.errors[:slug]).to include("can't be blank")
    end

    it 'generates a slug when one is not provided' do
      category = build(:category, name: 'Office Supplies', slug: nil)

      expect(category).to be_valid
      expect(category.slug).to eq('office-supplies')
    end

    it 'requires unique template slugs' do
      create(:category, user: nil, is_system: true, slug: 'salary')
      duplicate = build(:category, user: nil, is_system: true, slug: 'salary')

      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:slug]).to include('already exists')
    end

    it 'allows different users to share the same slug' do
      first = create(:user)
      second = create(:user)

      create(:category, user: first, is_system: true, slug: 'salary')
      category = build(:category, user: second, is_system: true, slug: 'salary')

      expect(category).to be_valid
    end
  end
end
