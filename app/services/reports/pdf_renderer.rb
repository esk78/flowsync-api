# frozen_string_literal: true

require 'fileutils'
require 'prawn'
require 'prawn/table'

module Reports
  class PdfRenderer
    UNCATEGORIZED = 'Uncategorized'
    MAX_DESCRIPTION_LENGTH = 60
    UTF8_FONT_FAMILIES = [
      {
        normal: '/usr/share/fonts/noto/NotoSans-Regular.ttf',
        bold: '/usr/share/fonts/noto/NotoSans-Bold.ttf'
      },
      {
        normal: '/usr/share/fonts/TTF/DejaVuSans.ttf',
        bold: '/usr/share/fonts/TTF/DejaVuSans-Bold.ttf'
      },
      {
        normal: '/usr/share/fonts/dejavu/DejaVuSans.ttf',
        bold: '/usr/share/fonts/dejavu/DejaVuSans-Bold.ttf'
      }
    ].freeze

    def initialize(data)
      @data = data
    end

    def render_to(path)
      FileUtils.mkdir_p(File.dirname(path.to_s))

      Prawn::Document.generate(path) do |pdf|
        configure_fonts(pdf)
        write_title(pdf)
        write_totals(pdf)
        write_category_summary(pdf)
        write_transactions(pdf)
      end
    end

    private

    attr_reader :data

    def configure_fonts(pdf)
      font_paths = utf8_font_paths
      return unless font_paths

      pdf.font_families.update('ReportSans' => font_paths)
      pdf.font 'ReportSans'
    end

    def utf8_font_paths
      UTF8_FONT_FAMILIES.find do |font_paths|
        font_paths.values.all? { |path| File.exist?(path) }
      end
    end

    def write_title(pdf)
      report = data.fetch(:report)
      user = data.fetch(:user)

      pdf.text 'Report', size: 20, style: :bold
      pdf.move_down 8
      pdf.text "Type: #{report.report_type}"
      pdf.text "Period: #{report.period_start} - #{report.period_end}"
      pdf.text "User Email: #{user.email}"
      pdf.move_down 16
    end

    def write_totals(pdf)
      pdf.text 'Totals', size: 14, style: :bold
      pdf.move_down 6
      pdf.table(
        [
          ['Total Income', decimal_to_s(data.fetch(:total_income))],
          ['Total Expenses', decimal_to_s(data.fetch(:total_expenses))],
          ['Net Amount', decimal_to_s(net_amount)]
        ],
        width: pdf.bounds.width,
        cell_style: { size: 9, padding: [4, 6, 4, 6], overflow: :shrink_to_fit }
      )
      pdf.move_down 16
    end

    def write_category_summary(pdf)
      pdf.text 'Category Summary', size: 14, style: :bold
      pdf.move_down 6
      rows = [['Category', 'Total Amount']]
      data.fetch(:by_category).each do |category, total|
        rows << [category_name(category), decimal_to_s(total)]
      end

      pdf.table(
        rows,
        header: true,
        width: pdf.bounds.width,
        cell_style: { size: 9, padding: [4, 6, 4, 6], overflow: :shrink_to_fit }
      ) do
        row(0).font_style = :bold
        row(0).background_color = 'EEEEEE'
      end
      pdf.move_down 16
    end

    def write_transactions(pdf)
      pdf.text 'Transactions', size: 14, style: :bold
      pdf.move_down 6
      rows = [['Date', 'Account', 'Category', 'Description', 'Direction', 'Currency', 'Amount']]

      data.fetch(:transactions).each do |transaction|
        rows << [
          transaction.occurred_on.to_s,
          transaction.account.name,
          category_name(transaction.category),
          truncated_description(transaction.description),
          transaction.direction,
          transaction.currency,
          decimal_to_s(transaction.amount)
        ]
      end

      pdf.table(
        rows,
        header: true,
        width: pdf.bounds.width,
        cell_style: { size: 7, padding: [3, 4, 3, 4], overflow: :shrink_to_fit }
      ) do
        row(0).font_style = :bold
        row(0).background_color = 'EEEEEE'
        columns(0).width = 55
        columns(1).width = 70
        columns(2).width = 70
        columns(4).width = 50
        columns(5).width = 40
        columns(6).width = 55
      end
    end

    def category_name(category)
      category&.name || UNCATEGORIZED
    end

    def truncated_description(description)
      text = description.to_s
      return text if text.length <= MAX_DESCRIPTION_LENGTH

      "#{text[0, MAX_DESCRIPTION_LENGTH - 3]}..."
    end

    def net_amount
      data.fetch(:total_income) - data.fetch(:total_expenses)
    end

    def decimal_to_s(value)
      value.is_a?(BigDecimal) ? value.to_s('F') : value.to_s
    end
  end
end
