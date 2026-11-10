class Drill < ApplicationRecord
  has_many :drill_participations, dependent: :destroy
  has_many :users, through: :drill_participations
  validates :title, presence: true, length: { maximum: 100 }
  validates :description, presence: true, length: { maximum: 2000 }
  validates :held_at, presence: true
end
