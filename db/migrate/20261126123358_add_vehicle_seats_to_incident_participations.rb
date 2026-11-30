# Who was in which vehicle on a call-out, and who drove it.
# - vehicle_id: the vehicle the person sat in (empty = came on their own, or Ej indsat)
# - drove: the person drove that vehicle (one driver per vehicle per call-out)
#
# This replaces two older ways of saying "drove": the role Chauffør (role 1) and the team leader's "Også chauffør".
# Nothing is lost: everyone who was Chauffør becomes Indsat with drove = true, and a leader who also drove gets
# drove = true. Old call-outs have no vehicle, so those drivers simply have drove without a vehicle.
# The role number 1 stays reserved in IncidentParticipation, so it's never reused.
class AddVehicleSeatsToIncidentParticipations < ActiveRecord::Migration[8.1]
  DRIVER = 1
  DEPLOYED = 0

  def up
    add_reference :incident_participations, :vehicle, foreign_key: true
    add_column :incident_participations, :drove, :boolean, null: false, default: false

    execute "UPDATE incident_participations SET drove = TRUE, role = #{DEPLOYED} WHERE role = #{DRIVER}"
    execute "UPDATE incident_participations SET drove = TRUE WHERE also_driver"
    remove_column :incident_participations, :also_driver

    # One driver per vehicle on a call-out.
    add_index :incident_participations, [ :incident_id, :vehicle_id ], unique: true, where: "drove AND vehicle_id IS NOT NULL",
              name: "index_incident_participations_one_driver_per_vehicle"
  end

  def down
    remove_index :incident_participations, name: "index_incident_participations_one_driver_per_vehicle"
    add_column :incident_participations, :also_driver, :boolean, null: false, default: false
    execute "UPDATE incident_participations SET also_driver = TRUE WHERE drove AND role = 3"
    execute "UPDATE incident_participations SET role = #{DRIVER} WHERE drove AND role = #{DEPLOYED}"
    remove_column :incident_participations, :drove
    remove_reference :incident_participations, :vehicle, foreign_key: true
  end
end
