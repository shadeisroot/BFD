class AddUniqueIndexToDrillParticipations < ActiveRecord::Migration[8.1]
  def change
    # The same person can only be on a drill once.
    add_index :drill_participations, [ :drill_id, :user_id ], unique: true
  end
end
