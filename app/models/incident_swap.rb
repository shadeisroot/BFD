# One line under "Blev nogen afløst undervejs?" on a call-out: out_user went home at clock ("02:30") and gets out_hours.
# in_user took over and gets in_hours (empty when nobody did). CrewTimeline works out who was there when.
class IncidentSwap < ApplicationRecord
  belongs_to :incident
  belongs_to :out_user, class_name: "User"
  belongs_to :in_user, class_name: "User", optional: true

  CLOCK = /\A([01]\d|2[0-3]):[0-5]\d\z/
  HOURS = { only_integer: true, greater_than_or_equal_to: 0 }.freeze

  # Whole sentences, because Incident shows them as they are.
  validates :clock, format: { with: CLOCK, message: ->(swap, _) { "Skriv hvad klokken var, da #{swap.out_user.name} tog hjem" } }
  validates :out_hours, numericality: { **HOURS, message: ->(swap, _) { "Skriv timer for #{swap.out_user.name}" } }
  validates :in_hours, numericality: { **HOURS, message: ->(swap, _) { "Skriv timer for #{swap.in_user.name}" } }, if: :in_user
end
