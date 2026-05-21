# frozen_string_literal: true

require 'rails_helper'

RSpec.describe ReportGenJob, type: :job do
  it 'calls ReportGeneratorService for an existing report' do
    report = create(:report)
    service = instance_double(ReportGeneratorService, call: true)

    allow(ReportGeneratorService).to receive(:new).with(report).and_return(service)

    described_class.perform_now(report.id)

    expect(service).to have_received(:call)
  end

  it 'marks the report failed when generation fails' do
    report = create(:report)
    service = instance_double(ReportGeneratorService)

    allow(ReportGeneratorService).to receive(:new).with(report).and_return(service)
    allow(service).to receive(:call).and_raise(StandardError, 'boom')

    described_class.perform_now(report.id)

    expect(report.reload.status).to eq('failed')
  end

  it 'discards missing reports' do
    expect {
      described_class.perform_now(-1)
    }.not_to raise_error
  end
end
