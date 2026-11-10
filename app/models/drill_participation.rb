class DrillParticipation < ApplicationRecord
  belongs_to :drill
  belongs_to :user
  add_index :drill_participations, [ :drill_id, :user_id ], unique: true
end
