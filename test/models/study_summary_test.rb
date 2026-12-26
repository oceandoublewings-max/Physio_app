require "test_helper"

class StudySummaryTest < ActiveSupport::TestCase
  test "weights accuracy by graded questions and preserves unmeasured days" do
    old = DailyStudyRecord.new
    assert_equal "—", StudySummary.new([old]).duration
    assert_nil StudySummary.new([old]).accuracy
    a = DailyStudyRecord.new(study_ms: 40_000, answered_count: 3, graded_count: 1, correct_count: 1)
    b = DailyStudyRecord.new(study_ms: 35_000, answered_count: 9, graded_count: 9, correct_count: 2)
    month = StudySummary.new([old, a, b])
    assert_equal 30, month.accuracy
    assert_equal 12, month.answered
    assert_equal 3, month.days
    assert_equal "1分", month.duration
  end

  test "streak crosses months and remains until the end of today" do
    today = Date.new(2027, 1, 1)
    days = [today - 2, today - 1].to_set
    assert_equal 2, StudySummary.streak(days, today)
    assert_equal 0, StudySummary.streak(days, today + 1)
    assert_equal 3, StudySummary.streak(days.add(today), today)
  end
end
