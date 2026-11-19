class Incident < ApplicationRecord
  def self.ransackable_attributes(auth_object = nil)
    %w[incident_number incident_description address occurred_at compensation vejle_incident_number]
  end

  def self.ransackable_associations(auth_object = nil)
    %w[users]
  end

  has_many :incident_participations, dependent: :destroy
  has_many :users, through: :incident_participations

  validates :compensation, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :incident_description, length: { maximum: 200 }
  validates :address, length: { maximum: 200 }
  validates :vejle_incident_number, length: { maximum: 50 }
  validate :number_unique_within_year

  private
    # Numbers start over at 1 every year, so a number may only be used once per year.
    # The database checks the same thing (index_incidents_on_number_and_year); this gives a readable message.
    def number_unique_within_year
      return if incident_number.blank? || occurred_at.blank?

      year = occurred_at.in_time_zone.year
      same = Incident.where(incident_number: incident_number, occurred_at: Time.zone.local(year).all_year)
      same = same.where.not(id: id) if persisted?
      errors.add(:incident_number, "er allerede brugt i #{year}") if same.exists?
    end
end
