# The team someone was on at the time of the call-out, so a team keeps its hours when someone changes team.
# Call-outs already saved get the team the person is on now: what team they were on before isn't known.
class AddTeamToIncidentParticipations < ActiveRecord::Migration[8.1]
  def up
    add_reference :incident_participations, :team, foreign_key: { on_delete: :nullify }
    execute <<~SQL
      UPDATE incident_participations SET team_id = users.team_id
      FROM users WHERE users.id = incident_participations.user_id
    SQL
  end

  def down
    remove_reference :incident_participations, :team
  end
end
