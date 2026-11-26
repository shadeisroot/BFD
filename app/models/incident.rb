class Incident < ApplicationRecord
  def self.ransackable_attributes(auth_object = nil)
    %w[incident_number incident_number_text incident_description address occurred_at compensation vejle_incident_number]
  end

  # The number as text, for the search box: typing "15" finds 15, 115, 150 … (a number can't be searched for "contains").
  ransacker :incident_number_text, type: :string do
    Arel::Nodes::NamedFunction.new("CAST", [ arel_table[:incident_number].as("text") ])
  end

  # The year a call-out happened, in Danish time (just after midnight on 1 January belongs to the new year).
  # The same as in the "number once per year" index in the database.
  YEAR_SQL = "EXTRACT(YEAR FROM (incidents.occurred_at AT TIME ZONE 'UTC') AT TIME ZONE 'Europe/Copenhagen')".freeze
  # The month, the same way (1-12). Used for the month headings on the call-out list.
  MONTH_SQL = "EXTRACT(MONTH FROM (incidents.occurred_at AT TIME ZONE 'UTC') AT TIME ZONE 'Europe/Copenhagen')".freeze

  # The order of the call-out list: the newest year first, and within each year by number.
  # Numbers start over every year, so number 151 from 2026 must come before number 180 from 2025.
  # Ransack uses these for sort_link(@q, :number): "Nr" flips the numbers within each year, the years stay newest first.
  scope :sort_by_number_desc, -> { order(Arel.sql("#{YEAR_SQL} DESC NULLS LAST, incidents.incident_number DESC NULLS LAST, incidents.id DESC")) }
  scope :sort_by_number_asc,  -> { order(Arel.sql("#{YEAR_SQL} DESC NULLS LAST, incidents.incident_number ASC NULLS LAST, incidents.id ASC")) }

  def self.ransackable_associations(auth_object = nil)
    %w[users]
  end

  # autosave: the crew picked on the form is saved together with the call-out (see assign_crew).
  has_many :incident_participations, dependent: :destroy, autosave: true
  has_many :users, through: :incident_participations

  # A new call-out gets its number before validation (see assign_number), so this only stops an empty or wrong number when editing.
  validates :incident_number, numericality: { only_integer: true, greater_than: 0, message: "skal være et helt tal over 0" }
  validates :compensation, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :incident_description, length: { maximum: 200 }
  validates :address, length: { maximum: 200 }
  validates :vejle_incident_number, length: { maximum: 50 }
  validate :number_unique_within_year
  validate :pin_in_denmark
  validate :crew_has_a_team_leader, if: :crew_assigned?
  validate :vehicles_are_fine, if: :crew_assigned?
  before_validation :assign_number, on: :create
  before_save :step_down_old_leader
  before_save :free_driver_seats

  # The next free number in a year: the highest number used that year + 1, so 1 on the first call-out of a new year.
  def self.next_number_for(year)
    where(occurred_at: Time.zone.local(year).all_year).maximum(:incident_number).to_i + 1
  end

  # Roughly Denmark, Bornholm included. A pin outside this is a mistake (e.g. a lookup that found a town abroad).
  DENMARK_LATITUDES = 54.5..57.8
  DENMARK_LONGITUDES = 8.0..15.3

  # How far back a call-out counts as recent (see recent?).
  RECENT = 30.days

  # Call-outs with a pin on the map.
  scope :with_pin, -> { where.not(latitude: nil).where.not(longitude: nil) }

  def pin?
    latitude.present? && longitude.present?
  end

  # A call-out from the last 30 days. Its pin on Udrykningskort is red; older ones are grey.
  def recent?
    occurred_at.present? && occurred_at >= RECENT.ago
  end

  # The crew from the form: { user_id => "deployed" | "not_deployed" } and who was team leader.
  # vehicles: { user_id => vehicle_id } for who sat in which vehicle, and drivers: [user_id, …] for who drove.
  # Leave vehicles out (nil) to keep the vehicles as they are.
  # People not in the list are taken off the call-out. Nothing is saved until the call-out is saved.
  def assign_crew(roles, leader_id, vehicles: nil, drivers: nil)
    roles = roles.to_h.to_h { |id, role| [ id.to_i, role.to_s ] }
                 .select { |_, role| IncidentParticipation::PICKABLE_ROLES.include?(role) }
    roles[leader_id.to_i] = "leader" if leader_id.present?

    # The admin account is not a real person, so it is never on a call-out.
    allowed = User.where(id: roles.keys).where.not(role: :admin).pluck(:id)

    incident_participations.each do |participation|
      if allowed.include?(participation.user_id)
        participation.role = roles[participation.user_id]
      else
        participation.mark_for_destruction
      end
    end

    (allowed - incident_participations.map(&:user_id)).each do |user_id|
      incident_participations.build(user_id: user_id, role: roles[user_id])
    end

    assign_vehicles(vehicles, drivers) unless vehicles.nil?
    @crew_assigned = true
  end

  # The crew as it will be saved (also before saving, e.g. when the form is shown again with an error).
  def crew
    incident_participations.reject(&:marked_for_destruction?)
  end

  def leader
    crew.find(&:leader?)
  end

  # Holdleder first, then Indsat, Chauffør and Ej indsat, by name within each.
  def crew_in_order
    order = %w[leader deployed not_deployed]
    crew.sort_by { |p| [ order.index(p.role), p.drove? ? 0 : 1, p.user.name ] }
  end

  # The vehicles that went out, each with the people in it (driver first). E.g. [[autosprøjte, [mette, jonas]], …]
  def vehicles_with_crew
    crew.select(&:vehicle).group_by(&:vehicle)
        .sort_by { |vehicle, _| vehicle.name }
        .map { |vehicle, people| [ vehicle, people.sort_by { |p| [ p.drove? ? 0 : 1, p.user.name ] } ] }
  end

  def total_hours
    crew.sum(&:hours)
  end

  private
    def crew_assigned?
      @crew_assigned
    end

    # Puts everyone in the vehicle the form says (or in none), and marks who drove.
    # Ej indsat sit in no vehicle (IncidentParticipation clears it), and only someone in a vehicle can have driven it.
    def assign_vehicles(vehicles, drivers)
      vehicles = vehicles.to_h.to_h { |user_id, vehicle_id| [ user_id.to_i, vehicle_id.presence&.to_i ] }
      drivers = Array(drivers).compact_blank.map(&:to_i)

      crew.each do |participation|
        vehicle_id = participation.not_deployed? ? nil : vehicles[participation.user_id]
        participation.vehicle_id = vehicle_id
        participation.drove = vehicle_id.present? && drivers.include?(participation.user_id)
      end
    end

    # One driver per vehicle, and a vehicle in the workshop can't be put on a call-out (unless it already was).
    def vehicles_are_fine
      crew.select(&:drove?).select(&:vehicle).group_by(&:vehicle).each do |vehicle, drivers|
        errors.add(:base, "Kun én kan være chauffør i #{vehicle.name}") if drivers.size > 1
      end
      crew.select { |p| p.vehicle&.workshop? && p.vehicle_id_changed? }.map(&:vehicle).uniq.each do |vehicle|
        errors.add(:base, "#{vehicle.name} er på værksted og kan ikke vælges")
      end
    end

    # The database allows one driver per vehicle per call-out. When the driver of a vehicle changes, the old
    # driver must step down before the new one is saved, or the database refuses it for a moment.
    def free_driver_seats
      incident_participations.each do |participation|
        next unless participation.persisted? && participation.drove_in_database
        next if participation.drove? && !participation.vehicle_id_changed? && !participation.marked_for_destruction?

        participation.update_columns(drove: false)
      end
    end

    # The pin is both numbers or neither, and it must be in Denmark.
    def pin_in_denmark
      return if latitude.blank? && longitude.blank?

      if latitude.blank? || longitude.blank?
        errors.add(:base, "Pinnen mangler en koordinat. Sæt pinnen igen på kortet")
      elsif !DENMARK_LATITUDES.cover?(latitude) || !DENMARK_LONGITUDES.cover?(longitude)
        errors.add(:base, "Pinnen skal ligge i Danmark")
      end
    end

    # Every call-out saved from the form needs one team leader, and it must be someone with the team leader role.
    # Only checked when the leader is new or changed, so old call-outs can still be edited if someone stops being team leader.
    def crew_has_a_team_leader
      current = leader
      if current.nil?
        errors.add(:base, "Vælg hvem der var holdleder")
      elsif (current.new_record? || current.role_changed? || current.user_id_changed?) && !current.user.team_leader?
        errors.add(:base, "#{current.user.name} er ikke holdleder")
      end
    end

    # The database allows only one team leader per call-out. When the leader is changed, the old leader
    # must step down before the new one is saved, or the database refuses it for a moment.
    def step_down_old_leader
      incident_participations.each do |participation|
        next unless participation.persisted? && participation.role_in_database == "leader"
        next if participation.leader? && !participation.marked_for_destruction?

        participation.update_columns(role: participation.marked_for_destruction? ? "deployed" : participation.role)
      end
    end

    # A new call-out gets the next number in the year it happened. Without a date, this year is used.
    def assign_number
      return if incident_number.present?

      year = (occurred_at || Time.current).in_time_zone.year
      self.incident_number = self.class.next_number_for(year)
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
