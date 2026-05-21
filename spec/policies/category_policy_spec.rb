# frozen_string_literal: true

require 'rails_helper'

RSpec.describe CategoryPolicy do
  let(:user) { create(:user, :without_callbacks) }
  let(:category) { create(:category, user:) }
  let(:system_category) { create(:category, :system) }
  let(:other_category) { create(:category) }

  it 'allows owners to manage custom categories' do
    policy = described_class.new(user, category)

    expect(policy).to be_show
    expect(policy).to be_update
    expect(policy).to be_destroy
  end

  it 'allows viewing but not mutating system categories' do
    policy = described_class.new(user, system_category)

    expect(policy).to be_show
    expect(policy).not_to be_update
    expect(policy).not_to be_destroy
  end

  it 'denies categories owned by other users' do
    policy = described_class.new(user, other_category)

    expect(policy).not_to be_show
    expect(policy).not_to be_update
    expect(policy).not_to be_destroy
  end

  it 'scopes records to current user categories and system categories' do
    category
    system_category
    other_category

    expect(described_class::Scope.new(user, Category).resolve).to contain_exactly(category, system_category)
  end
end
