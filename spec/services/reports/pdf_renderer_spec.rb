# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Reports::PdfRenderer do
  let(:user) { create(:user, email: 'reader@example.com') }
  let(:account) { create(:account, user:, name: 'Main Mono') }
  let(:food_category) { create(:category, user:, name: 'Food') }
  let(:report) do
    create(:report,
           user:,
           report_type: :cash_flow,
           format: :pdf,
           period_start: Date.new(2026, 5, 1),
           period_end: Date.new(2026, 5, 31))
  end
  let(:transaction) do
    create(:transaction,
           account:,
           category: food_category,
           amount: -250.75,
           currency: :UAH,
           description: 'Groceries',
           occurred_on: Date.new(2026, 5, 7))
  end
  let(:data) do
    {
      user:,
      report:,
      transactions: [transaction],
      total_income: BigDecimal('1500.25'),
      total_expenses: BigDecimal('250.75'),
      by_category: {
        food_category => BigDecimal('250.75')
      }
    }
  end
  let(:path) { Rails.root.join('tmp', 'spec', 'reports', 'cash_flow.pdf') }

  after do
    File.delete(path) if File.exist?(path)
  end

  it 'generates a non-empty PDF file' do
    described_class.new(data).render_to(path)

    expect(File.exist?(path)).to be(true)
    expect(File.size(path)).to be_positive
    expect(File.binread(path, 4)).to eq('%PDF')
  end

  it 'generates PDF content with UTF-8 report text' do
    user.update!(email: 'читач@example.com')
    account.update!(name: 'Основний рахунок')
    food_category.update!(name: 'Їжа')
    transaction.update!(description: 'Продукти у Львові')

    described_class.new(data).render_to(path)

    expect(File.exist?(path)).to be(true)
    expect(File.size(path)).to be_positive
    expect(File.binread(path, 4)).to eq('%PDF')
  end
end
