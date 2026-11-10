class Incident < ApplicationRecord
  has_many :incident_participations, dependent: :destroy
  has_many :users, through: :incident_participations

  validates :compensation, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :incident_description, length: { maximum: 200 }
  validates :address, length: { maximum: 200 }
  validates :vejle_incident_number, length: { maximum: 50 }
end
