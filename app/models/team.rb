# A team (Hold) on the station: a name, a color and its members.
# A team can have several team leaders: they are the members with the Holdleder role (see leaders).
# A call-out still has exactly one team leader (IncidentParticipation role "leader").
# Only admins create and change teams (TeamsController). Every team attends every drill, so drills have no team.
class Team < ApplicationRecord
  def self.ransackable_attributes(auth_object = nil)
    %w[name]
  end

  def self.ransackable_associations(auth_object = nil)
    []
  end

  # The colors you can pick. The classes for each are in TeamsHelper::COLORS.
  COLORS = %w[red sky emerald amber violet pink teal orange].freeze

  has_many :users, dependent: nil # a team with members can't be deleted (see can_be_deleted)
  # Call-outs remember the team people were on then. A deleted team's call-outs keep no team (the database clears it).
  has_many :incident_participations, dependent: nil

  normalizes :name, with: ->(name) { name.squish }

  validates :name, presence: true, length: { maximum: 30 }, uniqueness: { case_sensitive: false, message: "er allerede navnet på et andet hold" }
  validates :color, inclusion: { in: COLORS, message: "skal vælges" }

  before_destroy :can_be_deleted
  after_save :put_members_on_team

  # "Hold 2" before "Hold 10": shorter names first, then alphabetically.
  scope :ordered, -> { order(Arel.sql("char_length(teams.name), teams.name")) }

  # The team's leaders: its members with the Holdleder role, by name. Works on preloaded users too.
  def leaders
    users.select(&:team_leader?).sort_by(&:name)
  end

  # The members picked on the form, as user ids. They are moved onto the team when it is saved:
  # people who were on another team move here, and people left out end up without a team.
  attr_reader :member_ids

  def member_ids=(ids)
    @member_ids = Array(ids).compact_blank.map(&:to_i)
  end

  private
    def can_be_deleted
      return if users.none?

      errors.add(:base, "Holdet kan ikke slettes, fordi det har #{users.count == 1 ? "1 medlem" : "#{users.count} medlemmer"}. Flyt dem til et andet hold først.")
      throw :abort
    end

    def put_members_on_team
      return unless @member_ids

      users.where.not(id: @member_ids).update_all(team_id: nil)
      User.where(id: @member_ids).where.not(role: :admin).update_all(team_id: id) # the admin account is not a real person
      @member_ids = nil
    end
end
