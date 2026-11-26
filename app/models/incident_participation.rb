class IncidentParticipation < ApplicationRecord
  belongs_to :incident
  belongs_to :user

  # What the person did on the call-out. Never change the numbers, only add new ones
  # (the scoreboard and the "one leader" index in the database use them).
  enum :role, { deployed: 0, driver: 1, not_deployed: 2, leader: 3 }, default: :deployed, validate: true

  # Danish names for the roles, for showing on the pages.
  ROLE_NAMES = { "leader" => "Holdleder", "deployed" => "Indsat", "driver" => "Chauffør", "not_deployed" => "Ej indsat" }.freeze

  # The roles you can pick in the dropdown. The team leader is chosen separately.
  PICKABLE_ROLES = %w[deployed driver not_deployed].freeze

  # Ej indsat always gets 2 hours, whatever the call-out's compensation is.
  NOT_DEPLOYED_HOURS = 2

  validates :user_id, uniqueness: { scope: :incident_id }

  # Only the team leader can also have been the driver (also_driver). Anyone else's is always false,
  # e.g. when the admin picks another leader and the old one becomes Indsat.
  before_validation -> { self.also_driver = false unless leader? }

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

  # A driver: Chauffør, or the team leader who also drove.
  def drove?
    driver? || (leader? && also_driver?)
  end

  # Holdleder, Indsat and Chauffør get the call-out's compensation. Ej indsat always gets 2 hours.
  def hours
    not_deployed? ? NOT_DEPLOYED_HOURS : incident.compensation.to_i
  end
end
