class User < ApplicationRecord
  has_secure_password
  has_many :sessions, dependent: :destroy
  has_many :incident_participations, dependent: :destroy
  has_many :incidents, through: :incident_participations
  has_many :drill_participations, dependent: :destroy
  has_many :drills, through: :drill_participations
  normalizes :email, with: ->(e) { e.strip.downcase }

  validates :email, presence: true, uniqueness: true
  validates :name, presence: true
end
