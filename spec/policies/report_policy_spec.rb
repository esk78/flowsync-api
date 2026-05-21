# frozen_string_literal: true

require 'rails_helper'

RSpec.describe ReportPolicy do
  let(:user) { create(:user, :pro) }
  let(:report) { create(:report, user:) }
  let(:other_report) { create(:report) }

  it 'allows owners to show and create reports' do
    policy = described_class.new(user, report)

    expect(policy).to be_show
    expect(policy).to be_create
  end

  it 'denies reports owned by other users' do
    policy = described_class.new(user, other_report)

    expect(policy).not_to be_show
    expect(policy).not_to be_create
  end

  it 'scopes records to the current user' do
    report
    other_report

    expect(described_class::Scope.new(user, Report).resolve).to contain_exactly(report)
  end
end
