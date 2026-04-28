# frozen_string_literal: true

class ReportGeneratorService
  def initialize(report)
    @report  = report
    @user    = report.user
  end

  def call
    data     = collect_data
    file_path = generate_file(data)
    url       = upload(file_path)

    @report.update!(status: :ready, file_url: url)
  ensure
    # Always clean up the local temp file regardless of success or failure
    File.delete(file_path) if file_path && File.exist?(file_path)
  end

  private

  def collect_data
    transactions = @user.transactions
                        .confirmed
                        .for_period(@report.period_start, @report.period_end)
                        .includes(:category, :account)
                        .order(occurred_on: :asc)

    {
      user:         @user,
      report:       @report,
      transactions:,
      total_income:   transactions.incomes.sum(:amount),
      total_expenses: transactions.expenses.sum(:amount).abs,
      by_category:    group_by_category(transactions)
    }
  end

  def group_by_category(transactions)
    transactions
      .group_by(&:category)
      .transform_values { |txns| txns.sum(&:amount).abs }
      .sort_by { |_cat, total| -total }
  end

  def generate_file(data)
    case @report.format
    when 'pdf' then generate_pdf(data)
    when 'csv' then generate_csv(data)
    else raise ArgumentError, "Unknown format: #{@report.format}"
    end
  end

  def generate_pdf(data)
    path = Rails.root.join('tmp', "report_#{@report.id}.pdf")
    Reports::PdfRenderer.new(data).render_to(path)
    path.to_s
  end

  def generate_csv(data)
    path = Rails.root.join('tmp', "report_#{@report.id}.csv")
    Reports::CsvRenderer.new(data).render_to(path)
    path.to_s
  end

  def upload(file_path)
    key = "reports/#{@user.id}/#{@report.id}/#{File.basename(file_path)}"
    StorageService.upload(file_path, key:)
  end
end
