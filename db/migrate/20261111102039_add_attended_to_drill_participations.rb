class AddAttendedToDrillParticipations < ActiveRecord::Migration[8.1]
  def change
    # A row in drill_participations means "signed up". attended says if they actually turned up.
    add_column :drill_participations, :attended, :boolean, default: false, null: false
  end
end
