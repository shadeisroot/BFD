class DropDrillParticipations < ActiveRecord::Migration[8.1]
  # Drills no longer keep track of who was there. They only show when and where the next drill is.
  # The block describes the table, so the migration can be rolled back (the rows themselves are gone).
  def change
    drop_table :drill_participations do |t|
      t.references :drill, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.timestamps
      t.index [ :drill_id, :user_id ], unique: true
    end
  end
end
