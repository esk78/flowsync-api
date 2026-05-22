# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Report, type: :model do
  it { is_expected.to belong_to(:user) }
  it { is_expected.to validate_presence_of(:report_type) }
  it { is_expected.to validate_presence_of(:period_start) }
  it { is_expected.to validate_presence_of(:period_end) }
  it { is_expected.to validate_presence_of(:format) }

  it 'validates period_end after period_start' do
    report = build(:report, period_start: Date.current, period_end: Date.current)

    expect(report).not_to be_valid
    expect(report.errors[:period_end]).to include('must be after period_start')
  end

  it 'detects ready reports only when file_url is present' do
    ready = create(:report, :ready)
    processing = create(:report)

    expect(ready).to be_ready
    expect(processing).not_to be_ready
  end
end
