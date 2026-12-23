class Drill < ApplicationRecord
  # The allowed drill types. The key is saved in the database, the value is shown on the page.
  TYPES = {
    "smoke_diving" => "Røgdyk",
    "extrication" => "Frigørelse",
    "first_aid" => "Førstehjælp",
    "water" => "Vand",
    "team" => "Holdøvelse"
  }.freeze

  belongs_to :leader, class_name: "User", optional: true
  # The people who take it on another day, are fritaget or didn't come. Everyone else takes it on the drill's day.
  has_many :attendances, class_name: "DrillAttendance", dependent: :delete_all

  # Empty form fields arrive as "". Save them as empty (nil) instead.
  normalizes :location, :description, with: ->(value) { value.presence }

  validates :title, presence: true, length: { maximum: 100 }
  validates :description, length: { maximum: 280 }
  validates :held_at, presence: true
  validates :drill_type, inclusion: { in: TYPES.keys }
  validates :location, length: { maximum: 200 }
  # The hours everyone gets for taking the drill (see DrillTaking). Whole hours, like on call-outs.
  validates :hours, numericality: { only_integer: true, in: 1..24, message: "skal være mellem 1 og 24" }
  validate :ends_after_start

  # The form has one "Slut" field with just a time, e.g. "21:00".
  # end_time is not a database column; before saving it becomes ends_at on the same day as the start.
  attr_writer :end_time
  before_validation :apply_end_time
  # Without hours the drill gives its length, rounded up: 19:00–21:30 gives 3 hours. Without an end time, 1 hour.
  before_validation -> { self.hours = length_hours.ceil.clamp(1, 24) if hours.blank? }

  def end_time
    @end_time || ends_at&.strftime("%H:%M")
  end

  # Drills that haven't started yet, soonest first.
  scope :upcoming, -> { where(held_at: Time.current..).order(:held_at) }
  # Drills that have started or are over, newest first.
  scope :past, -> { where(held_at: ...Time.current).order(held_at: :desc) }

  # How long the drill is, in hours, e.g. 2.5. 0 when there is no end time.
  def length_hours
    ends_at && held_at ? (ends_at - held_at) / 1.hour : 0
  end

  # When the drill ends in people's calendars: an hour after it starts when there is no (sensible) end time.
  def calendar_ends_at
    ends_at && ends_at > held_at ? ends_at : held_at + 1.hour
  end

  # The Danish name of the type, e.g. "Røgdyk".
  def type_name
    TYPES[drill_type]
  end

  def upcoming?
    held_at.present? && held_at >= Time.current
  end

  # Everyone who must take the drill: the crew who had started by the drill's day, and everyone with an attendance
  # (someone who is fratrådt has no start date any more, see User::Departure).
  def crew
    User.crew.where(start_date: ..held_at.to_date).or(User.where.not(role: :admin).where(id: attendances.select(:user_id)))
  end

  def for?(user, attendance = nil)
    !user.admin? && (attendance.present? || (!user.left? && user.start_date <= held_at.to_date))
  end

  # How each person in the crew takes the drill, by name.
  def takings
    by_user = attendances.index_by(&:user_id)
    crew.order(:name).map { |user| DrillTaking.new(drill: self, user: user, attendance: by_user[user.id]) }
  end

  # How one person takes it, or nil when they aren't in the crew for it.
  def taking_for(user)
    attendance = attendances.find_by(user: user)
    DrillTaking.new(drill: self, user: user, attendance: attendance) if for?(user, attendance)
  end

  private
    def apply_end_time
      return if @end_time.nil? # the form didn't send the field, so leave ends_at alone

      if @end_time.blank?
        self.ends_at = nil
      elsif held_at.present?
        hour, minute = @end_time.split(":").map(&:to_i)
        self.ends_at = held_at.change(hour: hour, min: minute)
      end
    end

    def ends_after_start
      return if held_at.blank? || ends_at.blank?

      errors.add(:ends_at, "skal være efter start") if ends_at <= held_at
    end
end
