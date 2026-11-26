class IncidentParticipation < ApplicationRecord
  belongs_to :incident
  belongs_to :user
  # The vehicle the person sat in on this call-out (empty = came on their own, or Ej indsat).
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
  before_validation -> { self.vehicle = nil; self.drove = false }, if: :not_deployed?

  # The same rule as hours below, as SQL, for adding up hours in the database (scoreboard, Hold).
  # Written out in full: role 2 is not_deployed (Ej indsat), and it gets NOT_DEPLOYED_HOURS = 2.
  # A test checks that these numbers still match the role and the constant.
  HOURS_SUM_SQL = "SUM(CASE WHEN incident_participations.role = 2 THEN 2 ELSE incidents.compensation END)".freeze

  # The hours added up, for pluck or select. Needs incidents joined, e.g.
  # IncidentParticipation.joins(:incident).group(:user_id).pluck(:user_id, IncidentParticipation.hours_sum)
  def self.hours_sum
    Arel.sql(HOURS_SUM_SQL)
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
