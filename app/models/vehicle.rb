# One of the station's vehicles (Køretøjer). Admins add and change them on the Køretøjer page.
# On a call-out, people are put in the vehicles they sat in, and one of them is marked as the driver
# (IncidentParticipation vehicle + drove).
class Vehicle < ApplicationRecord
  # The number in the status column gets a name. Never change the numbers, only add new ones.
  enum :status, { in_service: 0, workshop: 1 }, default: :in_service, validate: true
  STATUS_NAMES = { "in_service" => "I drift", "workshop" => "På værksted" }.freeze

  has_many :incident_participations, dependent: nil # a vehicle used on call-outs can't be deleted (see can_be_deleted)

  # A normal number plate is 2 letters and 5 numbers: "AB 12 345".
  STANDARD_PLATE = /\A([A-Z]{2})(\d{2})(\d{3})\z/
  # A custom plate (ønskenummerplade) is 2 to 7 letters and numbers, with spaces wherever the owner wants them: "BRAND 1".
  PLATE_FORMAT = /\A[A-ZÆØÅ0-9](?: ?[A-ZÆØÅ0-9]){1,6}\z/

  normalizes :name, :vehicle_type, :callsign, with: ->(value) { value.squish.presence }
  # A normal plate always gets its spaces ("ab12345" and "AB-12-345" become "AB 12 345").
  # A custom one keeps the spaces it was typed with.
  normalizes :plate, with: ->(value) {
    plate = value.upcase.tr("-", " ").squish
    standard = plate.delete(" ").match(STANDARD_PLATE)
    (standard ? standard.captures.join(" ") : plate).presence
  }

  validates :name, presence: true, length: { maximum: 50 }, uniqueness: { case_sensitive: false, message: "er allerede navnet på et andet køretøj" }
  validates :vehicle_type, length: { maximum: 50 }
  validates :plate, format: { with: PLATE_FORMAT, message: "skal være 2 til 7 bogstaver og tal, f.eks. AB 12 345" }, allow_nil: true
  validates :callsign, length: { maximum: 30 }
  validates :seats, numericality: { only_integer: true, in: 1..20, message: "skal være et helt tal fra 1 til 20" }

  before_destroy :can_be_deleted

  scope :ordered, -> { order(:name) }

  def status_name
    STATUS_NAMES[status]
  end

  private
    def can_be_deleted
      count = incident_participations.distinct.count(:incident_id)
      return if count.zero?

      errors.add(:base, "#{name} kan ikke slettes, fordi det er brugt på #{count == 1 ? "1 udrykning" : "#{count} udrykninger"}. Sæt det på værksted i stedet.")
      throw :abort
    end
end
