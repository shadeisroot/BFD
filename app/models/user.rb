class User < ApplicationRecord
  def self.ransackable_attributes(auth_object = nil)
    %w[name]
  end

  def self.ransackable_associations(auth_object = nil)
    []
  end

  has_secure_password
  has_many :sessions, dependent: :destroy
  has_many :incident_participations, dependent: :destroy
  has_many :incidents, through: :incident_participations
  has_many :drill_participations, dependent: :destroy
  has_many :drills, through: :drill_participations
  # Drills this user leads. If the user is deleted, the drills stay and just lose their leader.
  has_many :led_drills, class_name: "Drill", foreign_key: :leader_id, inverse_of: :leader, dependent: :nullify
  normalizes :email, with: ->(e) { e.strip.downcase }

  # The number in the role column gets a name. Never change the numbers, only add new ones.
  enum :role, { member: 0, team_leader: 1, admin: 2 }, default: :member, validate: true

  # Danish names for the roles, for showing on the pages.
  ROLE_NAMES = { "member" => "Medlem", "team_leader" => "Holdleder", "admin" => "Administrator" }.freeze

  validates :email, presence: true, uniqueness: true
  validates :name, presence: true

  def role_name
    ROLE_NAMES[role]
  end

  # Admins and team leaders can create and edit incidents and drills.
  def can_manage_incidents_and_drills?
    admin? || team_leader?
  end
end
