class RemoveAttendedFromDrillParticipations < ActiveRecord::Migration[8.1]
  # From now on a row in drill_participations means "was at the drill" (a team leader ticked them off).
  # The old sign-ups where the person did not turn up are deleted, then the attended column goes.
  def up
    execute "DELETE FROM drill_participations WHERE attended = false"
    remove_column :drill_participations, :attended
  end

  def down
    add_column :drill_participations, :attended, :boolean, default: false, null: false
    execute "UPDATE drill_participations SET attended = true"
  end
end
