# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Admin::SyncSystemCategoriesService do
  it 'updates user system copies by slug and does not touch custom categories' do
    template = create(:category, user: nil, is_system: true, name: 'Revenue', slug: 'revenue', icon: 'wallet', color: '#00AA00', kind: :income)
    user = create(:user, :without_callbacks)
    copy = create(:category, user:, is_system: true, name: 'Old Revenue', slug: 'revenue', kind: :expense)
    custom = create(:category, user:, is_system: false, name: 'Custom Revenue', slug: 'custom-revenue')

    result = described_class.new.call

    expect(result.updated).to eq(1)
    expect(copy.reload).to have_attributes(name: template.name, icon: template.icon, color: template.color, kind: template.kind, slug: template.slug)
    expect(custom.reload.name).to eq('Custom Revenue')
  end
end
