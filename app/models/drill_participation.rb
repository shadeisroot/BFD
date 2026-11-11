class DrillParticipation < ApplicationRecord
  belongs_to :drill
  belongs_to :user

  validates :user_id, uniqueness: { scope: :drill_id }
end
