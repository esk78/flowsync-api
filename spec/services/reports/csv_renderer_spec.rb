# frozen_string_literal: true

require 'rails_helper'
require 'csv'

RSpec.describe Reports::CsvRenderer do
  let(:user) { create(:user, email: 'reader@example.com') }
  let(:account) { create(:account, user:, name: 'Main Mono') }
  let(:food_category) { create(:category, user:, name: 'Food') }
  let(:salary_category) { create(:category, :income, user:, name: 'Salary') }
  let(:report) do
    create(:report,
           :csv,
           user:,
           report_type: :cash_flow,
           period_start: Date.new(2026, 5, 1),
           period_end: Date.new(2026, 5, 31))
  end
  let(:salary) do
    create(:transaction,
           :income,
           account:,
           category: salary_category,
           amount: 1500.25,
           currency: :UAH,
           description: 'May salary',
           occurred_on: Date.new(2026, 5, 5))
  end
  let(:groceries) do
    create(:transaction,
           account:,
           category: food_category,
           amount: -250.75,
           currency: :UAH,
           description: 'Groceries',
           occurred_on: Date.new(2026, 5, 7))
  end
  let(:uncategorized) do
    create(:transaction,
           account:,
           category: nil,
           amount: -10.0,
           currency: :USD,
           description: nil,
           occurred_on: Date.new(2026, 5, 8))
  end
  let(:data) do
    {
      user:,
      report:,
      transactions: [salary, groceries, uncategorized],
      total_income: BigDecimal('1500.25'),
      total_expenses: BigDecimal('260.75'),
      by_category: {
        food_category => BigDecimal('250.75'),
        nil => BigDecimal('10.0'),
        salary_category => BigDecimal('1500.25')
      }
    }
  end
  let(:path) { Rails.root.join('tmp', 'spec', 'reports', 'cash_flow.csv') }

  after do
    File.delete(path) if File.exist?(path)
  end

  it 'writes report metadata, totals, category summary, and transactions' do
    described_class.new(data).render_to(path)

    rows = CSV.read(path)

    expect(rows).to include(['Report'])
    expect(rows).to include(['Type', 'cash_flow'])
    expect(rows).to include(['Period', '2026-05-01 - 2026-05-31'])
    expect(rows).to include(['User Email', 'reader@example.com'])

    expect(rows).to include(['Totals'])
    expect(rows).to include(['Total Income', '1500.25'])
    expect(rows).to include(['Total Expenses', '260.75'])
    expect(rows).to include(['Net Amount', '1239.5'])

    expect(rows).to include(['Category Summary'])
    expect(rows).to include(['Category', 'Total Amount'])
    expect(rows).to include(['Food', '250.75'])
    expect(rows).to include(['Uncategorized', '10.0'])
    expect(rows).to include(['Salary', '1500.25'])

    expect(rows).to include(['Transactions'])
    expect(rows).to include(['Date', 'Account', 'Category', 'Description', 'Direction', 'Currency', 'Amount'])
    expect(rows).to include(['2026-05-05', 'Main Mono', 'Salary', 'May salary', 'income', 'UAH', '1500.25'])
    expect(rows).to include(['2026-05-07', 'Main Mono', 'Food', 'Groceries', 'expense', 'UAH', '-250.75'])
    expect(rows).to include(['2026-05-08', 'Main Mono', 'Uncategorized', nil, 'expense', 'USD', '-10.0'])
  end
end
