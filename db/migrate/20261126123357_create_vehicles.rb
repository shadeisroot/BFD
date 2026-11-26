# The station's vehicles (Køretøjer). Admins add them on the Køretøjer page.
# status: 0 = in service (I drift), 1 = in the workshop (På værksted, can't be picked on new call-outs).
class CreateVehicles < ActiveRecord::Migration[8.1]
  def change
    create_table :vehicles do |t|
      t.string :name, null: false, limit: 50
      t.string :vehicle_type, limit: 50
      t.string :plate, limit: 20
      t.string :callsign, limit: 30
      t.integer :seats, null: false, default: 6
      t.integer :status, null: false, default: 0
      t.timestamps
    end
    add_index :vehicles, "lower(name)", unique: true, name: "index_vehicles_on_lower_name"
  end
end
