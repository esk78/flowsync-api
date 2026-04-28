# frozen_string_literal: true

class CreateReports < ActiveRecord::Migration[7.2]
  def change
    create_table :reports, id: :uuid do |t|
      t.references :user, null: false, foreign_key: true, type: :uuid

      t.integer :report_type,  null: false
      t.integer :format,       null: false, default: 0
      t.integer :status,       null: false, default: 0
      t.date    :period_start, null: false
      t.date    :period_end,   null: false

      # Populated by ReportGeneratorService after the file is uploaded
      t.string  :file_url

      t.timestamps null: false
    end

    add_index :reports, %i[user_id created_at]
  end
end
