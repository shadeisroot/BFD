# A team can have several team leaders. A team's leaders are now simply its members with the Holdleder role
# (User role team_leader), so the team's single leader column goes away. Nothing is lost: every team leader
# who was set here is a member of that team with the Holdleder role.
class RemoveLeaderFromTeams < ActiveRecord::Migration[8.1]
  def change
    remove_reference :teams, :leader, foreign_key: { to_table: :users }, index: { unique: true }
  end
end
