class User < ApplicationRecord
  # What the search on Mandskab can search in. auth_object is the person searching: only admins and team leaders
  # may search on address, so a member can't find out where someone lives by trying addresses.
  def self.ransackable_attributes(auth_object = nil)
    attributes = %w[name email phone radio_number crew_number]
    auth_object&.can_see_addresses? ? attributes + %w[address] : attributes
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
  has_many :sessions, dependent: :destroy
  has_many :incident_participations, dependent: :destroy
  has_many :incidents, through: :incident_participations
  # Drills this user leads. If the user is deleted, the drills stay and just lose their leader.
  has_many :led_drills, class_name: "Drill", foreign_key: :leader_id, inverse_of: :leader, dependent: :nullify
  normalizes :email, with: ->(e) { e.strip.downcase }

  # The day the person started in the fire brigade (Startdato). New users start today, so the form shows today's
  # date. Admin changes it for people who started before they were added here.
  attribute :start_date, :date, default: -> { Date.current }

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
  validates :start_date, presence: true

  # Whole years in the fire brigade on the given day, e.g. 25 on the day of a 25-year jubilæum.
  def years_of_service(on = Date.current)
    years = on.year - start_date.year
    years -= 1 if on.strftime("%m%d") < start_date.strftime("%m%d") # not yet this year's start day (works for 29 Feb too)
    [ years, 0 ].max
  end

  # "MS" for Mette Kjær Sørensen: the first letters of the first and last name.
  def initials
    name.split.values_at(0, -1).uniq.map { |word| word[0] }.join.upcase
  end

  def first_name
    name.split.first
  end

  def role_name
    ROLE_NAMES[role]
  end

  # Admins and team leaders can see everyone's address on Mandskab. Members only see their own.
  def can_see_addresses?
    admin? || team_leader?
  end

  def can_see_address_of?(user)
    can_see_addresses? || user == self
  end

  # Admins and team leaders can create and edit incidents and drills.
  def can_manage_incidents_and_drills?
    admin? || team_leader?
  end
end
