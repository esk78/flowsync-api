# frozen_string_literal: true

require 'rails_helper'

RSpec.describe ReportGeneratorService do
  let(:user) { create(:user, :pro) }
  let(:account) { create(:account, user:) }
  let(:report) do
    create(:report,
           :csv,
           user:,
           period_start: 1.month.ago.to_date,
           period_end: Date.current)
  end
  let(:renderer) { instance_double('Reports::CsvRenderer', render_to: true) }

  before do
    stub_const('Reports', Module.new) unless defined?(Reports)
    stub_const('Reports::CsvRenderer', class_double('Reports::CsvRenderer'))
    stub_const('Reports::PdfRenderer', class_double('Reports::PdfRenderer'))

    allow(Reports::CsvRenderer).to receive(:new).and_return(renderer)
    allow(Reports::PdfRenderer).to receive(:new).and_return(renderer)
    allow(StorageService).to receive(:upload).and_return('https://storage.example/report.csv')
    allow(File).to receive(:exist?).and_call_original
    allow(File).to receive(:delete).and_call_original
  end

  it 'collects confirmed transactions in the report period and uploads CSV output' do
    included = create(:transaction, :income, account:, amount: 100, occurred_on: 2.days.ago)
    create(:transaction, :pending, account:, amount: -50, occurred_on: 1.day.ago)
    create(:transaction, account:, amount: -75, occurred_on: 2.months.ago)

    described_class.new(report).call

    expect(Reports::CsvRenderer).to have_received(:new).with(
      hash_including(
        user:,
        report:,
        transactions: include(included),
        total_income: 100,
        total_expenses: 0
      )
    )
    expect(renderer).to have_received(:render_to).with(Rails.root.join('tmp', "report_#{report.id}.csv"))
    expect(StorageService).to have_received(:upload).with(
      Rails.root.join('tmp', "report_#{report.id}.csv").to_s,
      key: "reports/#{user.id}/#{report.id}/report_#{report.id}.csv"
    )
    expect(report.reload).to have_attributes(status: 'ready', file_url: 'https://storage.example/report.csv')
  end

  it 'uses the PDF renderer for PDF reports' do
    report.update!(format: :pdf)

    described_class.new(report).call

    expect(Reports::PdfRenderer).to have_received(:new)
  end

  it 'cleans up generated temp files' do
    allow(File).to receive(:exist?).and_return(true)
    allow(File).to receive(:delete)

    described_class.new(report).call

    expect(File).to have_received(:delete).with(Rails.root.join('tmp', "report_#{report.id}.csv").to_s)
  end
end
