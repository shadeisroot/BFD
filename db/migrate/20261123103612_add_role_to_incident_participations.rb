class AddRoleToIncidentParticipations < ActiveRecord::Migration[8.1]
  # What each person did on a call-out. The names live in IncidentParticipation:
  # 0 = Indsat, 1 = Chauffør, 2 = Ej indsat, 3 = Holdleder.
  # Everyone already on a call-out becomes Indsat, which is what they were until now.
  def change
    add_column :incident_participations, :role, :integer, default: 0, null: false

    # Only one team leader per call-out.
    add_index :incident_participations, :incident_id, unique: true, where: "role = 3",
              name: "index_incident_participations_one_leader"
  end
end
