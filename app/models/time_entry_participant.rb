# One person on an Andre timer entry (TimeEntry), with their hours. Half hours are allowed.
class TimeEntryParticipant < ApplicationRecord
  belongs_to :time_entry
  belongs_to :user

  validates :hours, numericality: { greater_than: 0, less_than_or_equal_to: 24, message: "skal være mellem 0,5 og 24" }
  validates :user_id, uniqueness: { scope: :time_entry_id }

  # The hours as a plain number: 2 or 1.5 (not 2.0).
  def hours_number
    TimeEntryParticipant.tidy(hours)
  end

  def self.tidy(number)
    number = number.to_d
    number.frac.zero? ? number.to_i : number.to_f
  end
end
