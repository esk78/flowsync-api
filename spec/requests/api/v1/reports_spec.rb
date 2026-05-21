# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Api::V1::Reports', type: :request do
  let(:user) { create(:user, :pro) }
  let(:headers) { auth_headers(user) }

  describe 'GET /api/v1/reports' do
    let!(:own_reports) { create_list(:report, 2, user:) }
    let!(:other_report) { create(:report) }

    it 'returns only current user reports with pagination meta' do
      get '/api/v1/reports', headers: headers

      expect(response).to have_http_status(:ok)
      expect(json_data.size).to eq(2)
      expect(json_data.pluck(:id)).not_to include(other_report.id.to_s)
      expect(json_meta).to include(:total, :page, :per_page, :total_pages)
    end

    it 'requires the pro reports feature' do
      starter = create(:user, :starter)

      get '/api/v1/reports', headers: auth_headers(starter)

      expect(response).to have_http_status(:payment_required)
    end
  end

  describe 'GET /api/v1/reports/:id' do
    it 'shows the current user report' do
      report = create(:report, :ready, user:)

      get "/api/v1/reports/#{report.id}", headers: headers

      expect(response).to have_http_status(:ok)
      expect(json_data[:id]).to eq(report.id.to_s)
      expect(json_data.dig(:attributes, :ready)).to be(true)
    end

    it 'returns 404 for another user report' do
      other_report = create(:report)

      get "/api/v1/reports/#{other_report.id}", headers: headers

      expect(response).to have_http_status(:not_found)
    end
  end

  describe 'POST /api/v1/reports' do
    let(:valid_params) do
      {
        report: {
          report_type:  'cash_flow',
          format:       'csv',
          period_start: 1.month.ago.to_date,
          period_end:   Date.current
        }
      }
    end

    it 'creates a report, enqueues generation, and returns a poll URL' do
      expect {
        post '/api/v1/reports', params: valid_params, headers: headers
      }.to have_enqueued_job(ReportGenJob)

      expect(response).to have_http_status(:accepted)
      expect(json_meta[:poll_url]).to match(%r{\A/api/v1/reports/.+})
    end

    it 'returns 422 for invalid date range' do
      post '/api/v1/reports',
           params:  {
             report: {
               report_type:  'cash_flow',
               format:       'csv',
               period_start: Date.current,
               period_end:   1.day.ago.to_date
             }
           },
           headers: headers

      expect(response).to have_http_status(:unprocessable_content)
    end
  end
end
