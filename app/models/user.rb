class User < ApplicationRecord
  def self.ransackable_attributes(auth_object = nil)
    %w[name email phone address radio_number crew_number]
  end

  # The team's name can be searched on Mandskab (team_name_… in the search field).
  def self.ransackable_associations(auth_object = nil)
    %w[team]
  end

  ransacker :phone, type: :string,
            formatter: proc { |v| v.to_s.gsub(/[[:space:]().-]/, "") } do |parent|
   parent.table[:phone]
  end

  has_secure_password
  # The team (Hold) the person is on. Empty = "Uden hold".
  belongs_to :team, optional: true
  # The team this person leads, if any (one team per leader). If the person is deleted, the team just loses its leader.
  has_one :led_team, class_name: "Team", foreign_key: :leader_id, inverse_of: :leader, dependent: :nullify
  has_many :sessions, dependent: :destroy
  has_many :incident_participations, dependent: :destroy
  has_many :incidents, through: :incident_participations
  # Drills this user leads. If the user is deleted, the drills stay and just lose their leader.
  has_many :led_drills, class_name: "Drill", foreign_key: :leader_id, inverse_of: :leader, dependent: :nullify
  normalizes :email, with: ->(e) { e.strip.downcase }

  normalizes :phone, with: ->(value) {
    phone = Phonelib.parse(value, "DK")
    phone.possible? ? phone.e164 : value.strip
  }

  # The number in the role column gets a name. Never change the numbers, only add new ones.
  enum :role, { member: 0, team_leader: 1, admin: 2 }, default: :member, validate: true

  # Danish names for the roles, for showing on the pages.
  ROLE_NAMES = { "member" => "Medlem", "team_leader" => "Holdleder", "admin" => "Administrator" }.freeze

  validates :email, presence: true, uniqueness: true
  validates :name, presence: true
  validates :address, length: { maximum: 100 }
  validates :phone, length: { maximum: 30, possible: true, allow_blank: true }
  validates :radio_number, length: { maximum: 30 }
  validates :crew_number, length: { maximum: 30 }
  validate :leader_stays_on_own_team

  # Someone who is no longer a team leader can't lead a team.
  after_update :step_down_as_team_leader, if: -> { saved_change_to_role? && !team_leader? }

  def role_name
    ROLE_NAMES[role]
  end

  # Admins and team leaders can create and edit incidents and drills.
  def can_manage_incidents_and_drills?
    admin? || team_leader?
  end

  private
    # A team's leader is always on that team. To move them, choose another leader for the team first.
    def leader_stays_on_own_team
      return unless led_team && will_save_change_to_team_id? && team_id != led_team.id

      errors.add(:team, "kan ikke skiftes, fordi #{name} er holdleder for #{led_team.name}. Vælg en anden holdleder for #{led_team.name} først")
    end

    def step_down_as_team_leader
      led_team&.update_column(:leader_id, nil)
    end
end
