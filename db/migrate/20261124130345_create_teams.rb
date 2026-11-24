# Teams (Hold) become real records instead of a number typed on each person.
# - teams: name, color (one of TeamsHelper::COLORS) and an optional team leader (one team per leader)
# - users.team_id points at the team; users.team_number goes away
# - drills.team_number goes away: every team attends every drill
#
# Existing data is moved over: every team number in use becomes "Hold <number>", with the color it already had
# (team 1 red, 2 blue, …), and a team leader who is on the team becomes its leader.
class CreateTeams < ActiveRecord::Migration[8.1]
  COLORS = %w[red sky emerald amber violet pink teal orange].freeze # the order team_color used for team 1, 2, 3 …
  TEAM_LEADER_ROLE = 1 # User.roles[:team_leader]

  class MigrationUser < ActiveRecord::Base
    self.table_name = "users"
  end

  class MigrationTeam < ActiveRecord::Base
    self.table_name = "teams"
  end

  def up
    create_table :teams do |t|
      t.string :name, null: false, limit: 30
      t.string :color, null: false, limit: 20
      t.references :leader, foreign_key: { to_table: :users }, index: { unique: true }
      t.timestamps
    end
    add_index :teams, "lower(name)", unique: true, name: "index_teams_on_lower_name"

    add_reference :users, :team, foreign_key: true

    MigrationUser.reset_column_information
    numbers = MigrationUser.where.not(team_number: [ nil, "" ]).distinct.pluck(:team_number)
    numbers.sort_by { |n| [ n.to_i.zero? ? 1 : 0, n.to_i, n ] }.each_with_index do |number, i|
      color = number.to_i.positive? ? COLORS[(number.to_i - 1) % COLORS.size] : COLORS[i % COLORS.size]
      members = MigrationUser.where(team_number: number)
      leader = members.where(role: TEAM_LEADER_ROLE).order(:name).first
      team = MigrationTeam.create!(name: "Hold #{number.strip}".first(30), color: color, leader_id: leader&.id)
      members.update_all(team_id: team.id)
    end

    remove_column :users, :team_number
    remove_column :drills, :team_number
  end

  def down
    add_column :drills, :team_number, :string
    add_column :users, :team_number, :string, limit: 30
    MigrationUser.reset_column_information
    MigrationTeam.find_each do |team|
      MigrationUser.where(team_id: team.id).update_all(team_number: team.name.delete_prefix("Hold ").first(30))
    end
    remove_reference :users, :team, foreign_key: true
    drop_table :teams
  end
end
