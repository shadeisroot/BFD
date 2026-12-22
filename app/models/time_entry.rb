# Andre timer: hours that don't come from a call-out, such as a meeting, a course or maintenance.
# One entry is one thing on one day, with the people who were there and each one's hours (TimeEntryParticipant).
# Team leaders and admin add them for anyone, and a member for themself. They count in Løndata straight away
# (see Paycheck).
class TimeEntry < ApplicationRecord
  # The types to pick from. Change the list here.
  KINDS = [ "Møde", "Trim", "Kursus", "Kørsel", "Vedligehold", "Andet" ].freeze

  belongs_to :created_by, class_name: "User", optional: true
  has_many :participants, -> { order(:id) }, class_name: "TimeEntryParticipant", inverse_of: :time_entry,
                                             dependent: :delete_all, autosave: true

  validates :kind, inclusion: { in: KINDS, message: "skal vælges" }
  validates :occurred_on, presence: { message: "skal udfyldes" }
  validates :description, presence: { message: "skal udfyldes" }, length: { maximum: 120 }
  validate :someone_was_there

  scope :newest_first, -> { order(occurred_on: :desc, id: :desc) }
  scope :within, ->(range) { where(occurred_on: range.begin.to_date..range.end.to_date) }

  # From the form: { "USER_ID" => "2", … } for everyone who was there.
  # Keeps the people already on the entry (with new hours), removes the ones left out, and adds the new ones.
  def people=(hours_by_user)
    wanted = hours_by_user.to_h.to_h { |id, hours| [ id.to_i, hours ] }.reject { |id, _| id.zero? }
    participants.each do |participant|
      if wanted.key?(participant.user_id)
        participant.hours = wanted.delete(participant.user_id)
      else
        participant.mark_for_destruction
      end
    end
    wanted.slice(*User.crew.where(id: wanted.keys).ids).each { |user_id, hours| participants.build(user_id: user_id, hours: hours) }
  end

  # Team leaders and admin can change or delete any entry. A member only one they added, with only themself on it.
  def editable_by?(user)
    user.can_manage_incidents_and_drills? || (created_by_id == user.id && present_participants.all? { |p| p.user_id == user.id })
  end

  # The people still on the entry (not the ones the form just took off).
  def present_participants
    participants.reject(&:marked_for_destruction?)
  end

  def total_hours
    present_participants.sum { |p| p.hours.to_i }
  end

  # The errors in Danish, for the form: "Beskrivelse skal udfyldes", "Timerne skal være mellem 1 og 24".
  ERROR_LABELS = { kind: "Type", occurred_on: "Dato", description: "Beskrivelse", "participants.hours": "Timerne" }.freeze

  def error_messages
    errors.map { |error| [ ERROR_LABELS[error.attribute], error.message ].compact.join(" ") }.uniq
  end

  private
    def someone_was_there
      errors.add(:base, "Vælg mindst én person") if present_participants.empty?
    end
end
