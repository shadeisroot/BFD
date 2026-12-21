# The hours everyone gets for taking a drill, and each person's own date when they take it another day (DrillAttendance).
class AddHoursToDrills < ActiveRecord::Migration[8.1]
  def change
    add_column :drills, :hours, :integer
    # Existing drills: their length, rounded up to whole hours (1 hour when there is no end time).
    up_only do
      execute "UPDATE drills SET hours = COALESCE(GREATEST(CEIL(EXTRACT(EPOCH FROM ends_at - held_at) / 3600), 1), 1)"
    end
    change_column_null :drills, :hours, false

    create_table :drill_attendances do |t|
      t.references :drill, null: false, index: false, foreign_key: { on_delete: :cascade } # covered by the unique index below
      t.references :user, null: false, foreign_key: { on_delete: :cascade }
      t.integer :status, null: false, default: 0
      t.datetime :held_at
      t.string :location
      t.string :note
      t.timestamps
    end
    add_index :drill_attendances, %i[drill_id user_id], unique: true
  end
end
