class DailyStudyRecord < ApplicationRecord
  belongs_to :user
  belongs_to :stamp
  validates :studied_on, presence: true, uniqueness: { scope: :user_id }

  def self.today
    Time.current.in_time_zone("Asia/Tokyo").to_date
  end

  # Caller holds the user row lock: daily record and collection are committed together.
  def self.award_for!(user, date: today)
    return if user.guest?
    existing = user.daily_study_records.find_by(studied_on: date)
    return existing if existing

    stamp = Stamp.available_on(date).to_a.select(&:image_available?).sample
    return unless stamp

    user.user_stamps.find_or_create_by!(stamp: stamp)
    user.daily_study_records.create!(stamp: stamp, studied_on: date)
  end

  # The caller holds the same user lock as award_for!.
  def record_answer!(question, selected, elapsed)
    self.answered_count += 1
    if %w[true_false choice].include?(question.qtype) && selected.is_a?(String)
      self.graded_count += 1
      self.correct_count += 1 if normalize(selected) == normalize(question.answer)
    end
    add_time(elapsed)
    save!
  end

  def add_time(elapsed)
    return unless elapsed.is_a?(Integer) && elapsed >= 0

    self.study_ms = [study_ms.to_i + elapsed.clamp(0, 600_000), 86_400_000].min
  end

  private

  def normalize(value)
    case (answer = value.to_s.strip)
    when "○", "◯", "〇" then "true"
    when "✕", "×", "✖" then "false"
    else answer
    end
  end
end
