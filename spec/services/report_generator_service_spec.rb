# frozen_string_literal: true

require 'rails_helper'
require 'csv'

RSpec.describe ReportGeneratorService do
  let(:user) { create(:user, :pro, email: 'report-owner@example.com') }
  let(:account) { create(:account, user:, name: 'Primary Account') }
  let(:category) { create(:category, user:, name: 'Consulting') }
  let(:report) do
    create(:report,
           :csv,
           user:,
           period_start: Date.new(2026, 5, 1),
           period_end: Date.new(2026, 5, 31))
  end
  let(:uploaded_files) { {} }

  before do
    allow(StorageService).to receive(:upload) do |path, key:|
      uploaded_files[key] = {
        path:,
        content: File.binread(path)
      }
      "https://storage.example/#{key}"
    end
  end

  after do
    Dir.glob(Rails.root.join('tmp', "report_#{report.id}.*")).each do |path|
      File.delete(path) if File.exist?(path)
    end
  end

  it 'collects confirmed transactions in the report period, renders CSV output, and uploads it' do
    income = create(:transaction,
                    :income,
                    account:,
                    category:,
                    amount: 100,
                    currency: :UAH,
                    description: 'Client payment',
                    occurred_on: Date.new(2026, 5, 10))
    expense = create(:transaction,
                     account:,
                     category:,
                     amount: -40.5,
                     currency: :UAH,
                     description: 'Hosting',
                     occurred_on: Date.new(2026, 5, 12))
    create(:transaction,
           :pending,
           account:,
           amount: -50,
           description: 'Pending ignored',
           occurred_on: Date.new(2026, 5, 11))
    create(:transaction,
           account:,
           amount: -75,
           description: 'Old ignored',
           occurred_on: Date.new(2026, 4, 30))

    described_class.new(report).call

    key = "reports/#{user.id}/#{report.id}/report_#{report.id}.csv"
    expect(StorageService).to have_received(:upload).with(
      Rails.root.join('tmp', "report_#{report.id}.csv").to_s,
      key:
    )
    expect(uploaded_files.fetch(key).fetch(:path)).to eq(Rails.root.join('tmp', "report_#{report.id}.csv").to_s)
    expect(uploaded_files.fetch(key).fetch(:content)).to be_present

    rows = CSV.parse(uploaded_files.fetch(key).fetch(:content))
    transaction_header_index = rows.index(['Date', 'Account', 'Category', 'Description', 'Direction', 'Currency', 'Amount'])
    transaction_rows = rows[(transaction_header_index + 1)..]

    expect(rows).to include(
      ['Total Income', '100.0'],
      ['Total Expenses', '40.5'],
      ['Net Amount', '59.5'],
      ['Consulting', '59.5']
    )
    expect(transaction_rows).to contain_exactly(
      ['2026-05-10', 'Primary Account', 'Consulting', 'Client payment', 'income', 'UAH', income.amount.to_s('F')],
      ['2026-05-12', 'Primary Account', 'Consulting', 'Hosting', 'expense', 'UAH', expense.amount.to_s('F')]
    )
    expect(transaction_rows.flatten).not_to include('Pending ignored', 'Old ignored')
    expect(report.reload).to have_attributes(status: 'ready', file_url: "https://storage.example/#{key}")
    expect(File).not_to exist(Rails.root.join('tmp', "report_#{report.id}.csv"))
  end

  it 'renders and uploads PDF output for PDF reports' do
    report.update!(format: :pdf)
    create(:transaction,
           account:,
           category:,
           amount: -42.5,
           currency: :UAH,
           description: 'Office supplies',
           occurred_on: Date.new(2026, 5, 12))

    described_class.new(report).call

    key = "reports/#{user.id}/#{report.id}/report_#{report.id}.pdf"
    expect(StorageService).to have_received(:upload).with(
      Rails.root.join('tmp', "report_#{report.id}.pdf").to_s,
      key:
    )
    expect(uploaded_files.fetch(key).fetch(:content)).to be_present
    expect(uploaded_files.fetch(key).fetch(:content).byteslice(0, 4)).to eq('%PDF')
    expect(report.reload).to have_attributes(status: 'ready', file_url: "https://storage.example/#{key}")
    expect(File).not_to exist(Rails.root.join('tmp', "report_#{report.id}.pdf"))
  end
end
