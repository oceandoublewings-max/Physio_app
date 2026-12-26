class AddStatsToDailyStudyRecords < ActiveRecord::Migration[7.1]
  def change
    add_column :daily_study_records, :study_ms, :bigint
    add_column :daily_study_records, :answered_count, :integer, default: 0, null: false
    add_column :daily_study_records, :graded_count, :integer, default: 0, null: false
    add_column :daily_study_records, :correct_count, :integer, default: 0, null: false
  end
end
