class Drill < ApplicationRecord
  # The allowed drill types. The key is saved in the database, the value is shown on the page.
  TYPES = {
    "smoke_diving" => "Røgdyk",
    "extrication" => "Frigørelse",
    "first_aid" => "Førstehjælp",
    "water" => "Vand",
    "team" => "Holdøvelse"
  }.freeze

  has_many :drill_participations, dependent: :destroy
  has_many :users, through: :drill_participations
  belongs_to :leader, class_name: "User", optional: true

  # Empty form fields arrive as "". Save them as empty (nil) instead.
  normalizes :team_number, :location, :description, with: ->(value) { value.presence }

  validates :title, presence: true, length: { maximum: 100 }
  validates :description, length: { maximum: 2000 }
  validates :held_at, presence: true
  validates :drill_type, inclusion: { in: TYPES.keys }
  validates :location, length: { maximum: 200 }
  validates :team_number, inclusion: { in: %w[1 2 3 4] }, allow_blank: true
  validate :ends_after_start

  # The form has one "Slut" field with just a time, e.g. "21:00".
  # end_time is not a database column; before saving it becomes ends_at on the same day as the start.
  attr_writer :end_time
  before_validation :apply_end_time

  def end_time
    @end_time || ends_at&.strftime("%H:%M")
  end

  # Drills that haven't started yet, soonest first.
  scope :upcoming, -> { where(held_at: Time.current..).order(:held_at) }
  # Drills that have started or are over, newest first.
  scope :past, -> { where(held_at: ...Time.current).order(held_at: :desc) }

  # The Danish name of the type, e.g. "Røgdyk".
  def type_name
    TYPES[drill_type]
  end

  def upcoming?
    held_at.present? && held_at >= Time.current
  end

  def signed_up?(user)
    drill_participations.exists?(user: user)
  end

  # Can this user sign up? Only for drills that haven't started, and only your own team on a team drill.
  def open_to?(user)
    upcoming? && (team_number.blank? || team_number == user.team_number)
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
