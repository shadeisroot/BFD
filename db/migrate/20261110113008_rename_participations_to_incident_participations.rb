class RenameParticipationsToIncidentParticipations < ActiveRecord::Migration[8.1]
  def change
    rename_table :participations, :incident_participations
  end
end
