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
  before_validation :assign_number, on: :create

  # The next free number in a year: the highest number used that year + 1, so 1 on the first call-out of a new year.
  # incident_number is text, so it is turned into a number first (anything that isn't a digit is ignored).
  def self.next_number_for(year)
    highest = where(occurred_at: Time.zone.local(year).all_year)
              .maximum(Arel.sql("CAST(NULLIF(regexp_replace(incident_number, '[^0-9]', '', 'g'), '') AS integer)"))
    highest.to_i + 1
  end

  private
    # A new call-out gets the next number in the year it happened. Without a date, this year is used.
    def assign_number
      return if incident_number.present?

      year = (occurred_at || Time.current).in_time_zone.year
      self.incident_number = self.class.next_number_for(year).to_s
    end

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
