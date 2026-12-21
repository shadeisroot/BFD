# Afløsning on a call-out: who went home, who took over, when, and the hours each of them gets.
# Everyone still has one row in incident_participations per call-out, so a person counts once however often they swap.
class CreateIncidentSwaps < ActiveRecord::Migration[8.1]
  def change
    create_table :incident_swaps do |t|
      t.references :incident, null: false, foreign_key: { on_delete: :cascade }
      t.string :clock, limit: 5, null: false # "02:30"
      t.references :out_user, null: false, foreign_key: { to_table: :users, on_delete: :cascade }
      t.references :in_user, foreign_key: { to_table: :users, on_delete: :nullify } # empty = nobody took over
      t.integer :out_hours, null: false
      t.integer :in_hours
      t.timestamps
      t.check_constraint "out_hours >= 0 AND (in_hours IS NULL OR in_hours >= 0)", name: "swap_hours_non_negative"
    end

    # Who sat where after each swap: { "02:30" => { user_id => [ vehicle_id, seat ] } }.
    add_column :incidents, :seats_after, :jsonb, null: false, default: {}

    change_table :incident_participations, bulk: true do |t|
      t.boolean :from_start, null: false, default: true   # false = only came as a replacement
      t.integer :paid_hours                               # set when a swap decides the hours, otherwise the usual rule
      t.boolean :later_leader, null: false, default: false # took over as holdleder
      t.boolean :later_drove, null: false, default: false  # drove after a swap
    end
    add_check_constraint :incident_participations, "paid_hours IS NULL OR paid_hours >= 0", name: "paid_hours_non_negative"
  end
end
