class IncidentParticipation < ApplicationRecord
  belongs_to :incident
  belongs_to :user
  # The vehicle the person sat in on this call-out (empty = came on their own, or Ej indsat), and where in it:
  # seat 0 is the driver's seat (drove is then true), 1 the front passenger seat, 2 and up the seats behind.
  belongs_to :vehicle, optional: true

  # What the person did on the call-out. Never change the numbers, only add new ones
  # (the scoreboard and the "one leader" index in the database use them).
  # Number 1 was "driver" (Chauffør). Who drove is now the drove column (the driver of a vehicle),
  # so 1 is no longer used, but it stays reserved so it's never given to something else.
  enum :role, { deployed: 0, not_deployed: 2, leader: 3 }, default: :deployed, validate: true

  # Danish names for the roles, for showing on the pages.
  ROLE_NAMES = { "leader" => "Holdleder", "deployed" => "Indsat", "not_deployed" => "Ej indsat" }.freeze

  # The roles you can pick in the dropdown. The team leader is chosen separately, and who drove comes from the vehicles.
  PICKABLE_ROLES = %w[deployed not_deployed].freeze

  # Ej indsat always gets 2 hours, whatever the call-out's compensation is.
  NOT_DEPLOYED_HOURS = 2

  validates :user_id, uniqueness: { scope: :incident_id }

  # Ej indsat didn't go out, so they sit in no vehicle and drove nothing.
  before_validation -> { self.vehicle = nil; self.seat = nil; self.drove = false }, if: :not_deployed?

  # The same rule as hours below, as SQL, for adding up hours in the database (scoreboard, Hold).
  # Written out in full: role 2 is not_deployed (Ej indsat), and it gets NOT_DEPLOYED_HOURS = 2.
  # A test checks that these numbers still match the role and the constant.
  HOURS_SUM_SQL = "SUM(CASE WHEN incident_participations.role = 2 THEN 2 ELSE incidents.compensation END)".freeze

  # The hours added up, for pluck or select. Needs incidents joined, e.g.
  # IncidentParticipation.joins(:incident).group(:user_id).pluck(:user_id, IncidentParticipation.hours_sum)
  def self.hours_sum
    Arel.sql(HOURS_SUM_SQL)
  end

  # What a seat is called on the pages: "Chauffør" (or "Chauffør / Holdleder" when the holdleder drove),
  # "Holdleder" on the passenger seat when the holdleder sits there, and the other seats 1, 2, 3 … from the front.
  # leader: whether the person in this seat is the holdleder. leader_in_front: whether the holdleder sits on the passenger seat.
  # The form draws the same names in vehicle_seats_controller.js.
  def self.seat_label(seat, leader:, leader_in_front:)
    return "" if seat.nil?
    return leader ? "Chauffør / Holdleder" : "Chauffør" if seat.zero?
    return "Holdleder" if seat == 1 && leader

    (leader_in_front ? seat - 1 : seat).to_s
  end

  def role_name
    ROLE_NAMES[role]
  end

  # What the person did, in one word: Holdleder, Chauffør (drove a vehicle), Indsat or Ej indsat.
  def role_label
    !leader? && drove? ? "Chauffør" : role_name
  end

  # Holdleder and Indsat (also the driver) get the call-out's compensation. Ej indsat always gets 2 hours.
  def hours
    not_deployed? ? NOT_DEPLOYED_HOURS : incident.compensation.to_i
  end
end
