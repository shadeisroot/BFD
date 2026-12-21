# One person on an Andre timer entry (TimeEntry), with their hours. Always whole hours, like call-outs:
# what is typed is rounded up to the next whole hour (1,5 → 2).
class TimeEntryParticipant < ApplicationRecord
  belongs_to :time_entry
  belongs_to :user

  validates :hours, numericality: { only_integer: true, in: 1..24, message: "skal være mellem 1 og 24" }
  validates :user_id, uniqueness: { scope: :time_entry_id }

  # "1,5" or "1.5" from the form becomes 2. Blank stays blank, so it fails the validation.
  def hours=(value)
    super(value.blank? ? nil : value.to_s.tr(",", ".").to_d.ceil)
  end
end
