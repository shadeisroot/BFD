# One person's own way of taking a drill, when it isn't simply on the drill's day. No row means they take it that day.
#   moved:   they take it another day (held_at, and maybe where and a note). The hours come on that day.
#            No one approves it; they write it themselves ("Jeg kan ikke den dag", MyDrillDatesController).
#   exempt:  a team leader set them as fritaget. No hours.
#   no_show: a team leader pressed "Kom ikke" after their day. No hours until they pick a new date, which makes it moved.
#   attended: they took it on the drill's day. Only written down when someone becomes fratrådt (User::Departure).
class DrillAttendance < ApplicationRecord
  belongs_to :drill
  belongs_to :user

  enum :status, { moved: 0, exempt: 1, no_show: 2, attended: 3 }, validate: true

  normalizes :location, :note, with: ->(value) { value.presence }

  validates :held_at, presence: { message: "skal udfyldes" }, if: :moved?
  validates :location, :note, length: { maximum: 200 }
  validates :user_id, uniqueness: { scope: :drill_id }
  validate :new_date_not_passed

  private
    # A new date must be today or later: the hours come when the day has come, not for a day you already missed.
    def new_date_not_passed
      return unless moved? && held_at && will_save_change_to_held_at?

      errors.add(:held_at, "kan ikke være før i dag") if held_at < Time.current.beginning_of_day
    end
end
