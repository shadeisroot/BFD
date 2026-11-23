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

  def role_name
    ROLE_NAMES[role]
  end

  # Holdleder, Indsat and Chauffør get the call-out's compensation. Ej indsat always gets 2 hours.
  def hours
    not_deployed? ? NOT_DEPLOYED_HOURS : incident.compensation.to_i
  end
end
