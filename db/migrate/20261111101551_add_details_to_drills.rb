class AddDetailsToDrills < ActiveRecord::Migration[8.1]
  def change
    # What kind of drill it is, e.g. "smoke_diving". The list of allowed values lives in the Drill model.
    add_column :drills, :drill_type, :string, limit: 30
    # held_at is when the drill starts, ends_at is when it ends.
    add_column :drills, :ends_at, :datetime
    add_column :drills, :location, :string, limit: 200
    # Empty means everyone can join; "1" to "4" means only that team.
    add_column :drills, :team_number, :string
    # The person leading the drill. It points to the users table, and may be empty.
    add_reference :drills, :leader, null: true, foreign_key: { to_table: :users }
  end
end
