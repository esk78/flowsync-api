# frozen_string_literal: true

require 'csv'
require 'fileutils'

module Reports
  class CsvRenderer
    UNCATEGORIZED = 'Uncategorized'

    def initialize(data)
      @data = data
    end

    def render_to(path)
      FileUtils.mkdir_p(File.dirname(path.to_s))

      CSV.open(path, 'w') do |csv|
        write_report_section(csv)
        write_totals_section(csv)
        write_category_summary_section(csv)
        write_transactions_section(csv)
      end
    end

    private

    attr_reader :data

    def write_report_section(csv)
      report = data.fetch(:report)
      user = data.fetch(:user)

      csv << ['Report']
      csv << ['Type', report.report_type]
      csv << ['Period', "#{report.period_start} - #{report.period_end}"]
      csv << ['User Email', user.email]
      csv << []
    end

    def write_totals_section(csv)
      csv << ['Totals']
      csv << ['Total Income', decimal_to_s(data.fetch(:total_income))]
      csv << ['Total Expenses', decimal_to_s(data.fetch(:total_expenses))]
      csv << ['Net Amount', decimal_to_s(net_amount)]
      csv << []
    end

    def write_category_summary_section(csv)
      csv << ['Category Summary']
      csv << ['Category', 'Total Amount']

      data.fetch(:by_category).each do |category, total|
        csv << [category_name(category), decimal_to_s(total)]
      end

      csv << []
    end

    def write_transactions_section(csv)
      csv << ['Transactions']
      csv << ['Date', 'Account', 'Category', 'Description', 'Direction', 'Currency', 'Amount']

      data.fetch(:transactions).each do |transaction|
        csv << [
          transaction.occurred_on.to_s,
          transaction.account.name,
          category_name(transaction.category),
          transaction.description,
          transaction.direction,
          transaction.currency,
          decimal_to_s(transaction.amount)
        ]
      end
    end

    def category_name(category)
      category&.name || UNCATEGORIZED
    end

    def net_amount
      data.fetch(:total_income) - data.fetch(:total_expenses)
    end

    def decimal_to_s(value)
      value.is_a?(BigDecimal) ? value.to_s('F') : value.to_s
    end
  end
end
