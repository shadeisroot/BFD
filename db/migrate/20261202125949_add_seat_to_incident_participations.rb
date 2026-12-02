# Where each person sat in their vehicle on a call-out. 0 is the driver's seat, 1 the front passenger seat
# (where the holdleder sits), and 2 and up the seats behind. Empty when the person wasn't in a vehicle.
# The pages number the seats: Chauffør, Holdleder, then 1, 2, 3 … (see IncidentParticipation::SeatLabels).
class AddSeatToIncidentParticipations < ActiveRecord::Migration[8.1]
  # Only the columns this migration needs, so it keeps working if the model changes later.
  class Participation < ActiveRecord::Base
    self.table_name = "incident_participations"
  end

  LEADER = 3 # IncidentParticipation role "leader"

  def up
    add_column :incident_participations, :seat, :integer
    add_index :incident_participations, %i[incident_id vehicle_id seat], unique: true,
              where: "vehicle_id IS NOT NULL AND seat IS NOT NULL", name: "index_incident_participations_one_person_per_seat"

    # Old call-outs: the driver in seat 0, the holdleder (if they rode along) on the passenger seat,
    # and everyone else in the free seats from the front, in the order they were added.
    Participation.where.not(vehicle_id: nil).order(:id).group_by { |p| [ p.incident_id, p.vehicle_id ] }.each_value do |people|
      driver = people.find(&:drove)
      leader = people.find { |p| p.role == LEADER && !p.drove }
      driver&.update_columns(seat: 0)
      leader&.update_columns(seat: 1)
      free = (1..).lazy.reject { |n| n == 1 && leader }
      (people - [ driver, leader ]).zip(free.first(people.size)).each { |p, seat| p.update_columns(seat: seat) }
    end
  end

  def down
    remove_index :incident_participations, name: "index_incident_participations_one_person_per_seat"
    remove_column :incident_participations, :seat
  end
end
