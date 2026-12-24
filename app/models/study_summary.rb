# Shared by the calendar and the widget snapshot. Months use weighted accuracy.
class StudySummary
  attr_reader :days, :answered, :graded, :correct, :milliseconds

  def initialize(records)
    @days = records.size
    @answered = records.sum(&:answered_count)
    @graded = records.sum(&:graded_count)
    @correct = records.sum(&:correct_count)
    times = records.filter_map(&:study_ms)
    @milliseconds = times.sum if times.any? || records.empty?
  end

  def accuracy
    (100.0 * correct / graded).round if graded.positive?
  end

  def duration(compact: false)
    return "—" if milliseconds.nil?
    return "1分未満" if milliseconds.between?(1, 59_999)
    minutes = milliseconds / 60_000
    return "#{minutes}分" if compact || minutes < 60

    "#{minutes / 60}時間#{minutes % 60}分"
  end

  def self.streak(dates, today)
    cursor = dates.include?(today) ? today : today - 1
    last = cursor
    cursor -= 1 while dates.include?(cursor)
    (last - cursor).to_i
  end

  def self.snapshot(user, today: DailyStudyRecord.today)
    records = user.daily_study_records
    record = records.includes(:stamp).find_by(studied_on: today)
    stats = new([record].compact)
    {
      date: today.iso8601, time_zone: "Asia/Tokyo",
      study_ms: stats.milliseconds, answered_count: stats.answered,
      graded_count: stats.graded, correct_count: stats.correct,
      accuracy_percent: stats.accuracy, stamp_id: record&.stamp_id,
      stamp_name: record&.stamp&.name,
      streak_days: streak(records.pluck(:studied_on).to_set, today)
    }
  end
end
