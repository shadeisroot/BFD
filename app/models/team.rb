# A team (Hold) on the station: a name, a color, an optional team leader, and its members.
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

  belongs_to :leader, class_name: "User", optional: true
  has_many :users, dependent: nil # a team with members can't be deleted (see can_be_deleted)

  normalizes :name, with: ->(name) { name.squish }

  validates :name, presence: true, length: { maximum: 30 }, uniqueness: { case_sensitive: false, message: "er allerede navnet på et andet hold" }
  validates :color, inclusion: { in: COLORS, message: "skal vælges" }
  validates :leader_id, uniqueness: { message: "leder allerede et andet hold" }, allow_nil: true
  validate :leader_is_a_team_leader

  before_destroy :can_be_deleted
  after_save :put_members_on_team

  # "Hold 2" before "Hold 10": shorter names first, then alphabetically.
  scope :ordered, -> { order(Arel.sql("char_length(teams.name), teams.name")) }

  # The members picked on the form, as user ids. They are moved onto the team when it is saved:
  # people who were on another team move here, and people left out end up without a team.
  # The team leader is always a member.
  attr_reader :member_ids

  def member_ids=(ids)
    @member_ids = Array(ids).compact_blank.map(&:to_i)
  end

  private
    def leader_is_a_team_leader
      errors.add(:leader, "skal have rollen Holdleder") if leader && !leader.team_leader?
    end

    def can_be_deleted
      return if users.none?

      errors.add(:base, "Holdet kan ikke slettes, fordi det har #{users.count == 1 ? "1 medlem" : "#{users.count} medlemmer"}. Flyt dem til et andet hold først.")
      throw :abort
    end

    def put_members_on_team
      ids = @member_ids
      ids = (ids || []) | [ leader_id ] if ids || saved_change_to_leader_id?
      return unless ids

      ids = ids.compact
      users.where.not(id: ids).update_all(team_id: nil) if @member_ids
      User.where(id: ids).where.not(role: :admin).update_all(team_id: id) # the admin account is not a real person
      @member_ids = nil
    end
end
