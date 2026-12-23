class Incident < ApplicationRecord
  include Relief

  VALID_CATEGORY_IDS = IncidentCategoriesHelper::INCIDENT_CATEGORY_OPTIONS.map { |_, id| id.to_i }.freeze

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

  # The newest call-outs first, for the "Seneste udrykninger" lists.
  scope :newest_first, -> { order(occurred_at: :desc, id: :desc) }

  def self.ransackable_associations(auth_object = nil)
    %w[users]
  end

  # The categories used most on call-outs the last 12 months, most used first: [[category_id, times], …].
  # They are the quick buttons above Kategori / type on the form.
  def self.most_used_categories(limit = 10)
    where(occurred_at: 12.months.ago..).where.not(category_id: nil)
      .group(:category_id).order(count_all: :desc, category_id: :asc).limit(limit).count.to_a
  end

  # Where a new call-out starts out on the form (Sted). Most call-outs are in the station's own town.
  DEFAULT_PLACE = "Børkop".freeze

  # autosave: the crew picked on the form is saved together with the call-out (see assign_crew).
  has_many :incident_participations, dependent: :destroy, autosave: true
  has_many :users, through: :incident_participations

  # A new call-out gets its number before validation (see assign_number), so this only stops an empty or wrong number when editing.
  validates :incident_number, numericality: { only_integer: true, greater_than: 0, message: "skal være et helt tal over 0" }
  validates :category_id, inclusion: { in: VALID_CATEGORY_IDS, message: "er ugyldig" }, allow_nil: true
  validates :compensation, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :incident_description, length: { maximum: 200 }
  validates :address, length: { maximum: 200 }
  validates :vejle_incident_number, length: { maximum: 50 }
  validate :number_unique_within_year
  validate :crew_has_a_team_leader, if: :crew_assigned?
  validate :vehicles_are_fine, if: :crew_assigned?
  before_validation :assign_number, on: :create
  before_save :step_down_old_leader
  before_save :free_seats

  # The next free number in a year: the highest number used that year + 1, so 1 on the first call-out of a new year.
  def self.next_number_for(year)
    where(occurred_at: Time.zone.local(year).all_year).maximum(:incident_number).to_i + 1
  end

  # The crew from the form: { user_id => "deployed" | "not_deployed" } and who was team leader.
  # vehicles: { user_id => vehicle_id } for who sat in which vehicle, and seats: { user_id => seat } for where in it
  # (0 is the driver's seat, 1 the front passenger seat, 2 and up behind). Leave vehicles out (nil) to keep them as they are.
  # swaps and seats_after: who was relieved along the way, and who sat where after that (see Incident::Relief).
  # People not in the list are taken off the call-out. Nothing is saved until the call-out is saved.
  def assign_crew(roles, leader_id, vehicles: nil, seats: nil, swaps: [], seats_after: {})
    roles = roles.to_h.to_h { |id, role| [ id.to_i, role.to_s ] }
                 .select { |_, role| IncidentParticipation::PICKABLE_ROLES.include?(role) }
    roles[leader_id.to_i] = "leader" if leader_id.present?
    roles = roles.slice(*pickable_people.where(id: roles.keys).ids)

    build_swaps(swaps)
    wanted = current_swaps.filter_map(&:in_user_id).index_with { { role: "deployed", from_start: false, vehicle_id: nil, seat: nil, drove: false } }
    wanted.merge!(roles.transform_values { |role| { role: role, from_start: true } })

    incident_participations.each do |participation|
      attributes = wanted.delete(participation.user_id)
      attributes ? participation.assign_attributes(attributes) : participation.mark_for_destruction
    end
    wanted.each { |user_id, attributes| incident_participations.build(user_id: user_id, **attributes) }

    assign_vehicles(vehicles, seats) unless vehicles.nil?
    apply_swaps(seats_after)
    @crew_assigned = true
  end

  # The crew as it will be saved (also before saving, e.g. when the form is shown again with an error).
  def crew
    incident_participations.reject(&:marked_for_destruction?)
  end

  # The ones who were there when the call-out began, without those who only came as replacements.
  def start_crew
    crew.select(&:from_start?)
  end

  # The holdleder from the start. Someone may have taken over later (IncidentParticipation#later_leader).
  def leader
    crew.find(&:leader?)
  end

  # Who can be on the call-out: the crew, and those who were on it already but are fratrådt now.
  def pickable_people
    User.crew_and(incident_participations.select(&:persisted?).map(&:user_id))
  end

  # A saved call-out without a holdleder. Whoever edits it must pick one.
  def missing_leader?
    persisted? && !IncidentParticipation.leader.exists?(incident_id: id)
  end

  # Holdleder first, then Indsat, Chauffør and Ej indsat, by name within each.
  def crew_in_order
    order = %w[leader deployed not_deployed]
    crew.sort_by { |p| [ order.index(p.shown_role), p.ever_drove? ? 0 : 1, p.user.name ] }
  end

  # The vehicles that went out.
  def vehicles
    crew.filter_map(&:vehicle).uniq.sort_by(&:name)
  end

  def total_hours
    crew.sum(&:hours)
  end

  private
    def crew_assigned?
      @crew_assigned
    end

    # Puts everyone in the vehicle and seat the form says (or in none). Whoever sits in seat 0 drove.
    # Ej indsat sit in no vehicle (IncidentParticipation clears it).
    # The holdleder always sits on the passenger seat (seat 1) unless they drove, so if the form puts them further back,
    # they swap with whoever sits there.
    def assign_vehicles(vehicles, seats)
      vehicles = vehicles.to_h.to_h { |user_id, vehicle_id| [ user_id.to_i, vehicle_id.presence&.to_i ] }
      seats = seats.to_h.to_h { |user_id, seat| [ user_id.to_i, seat.presence&.to_i ] }

      start_crew.each do |participation|
        vehicle_id = participation.not_deployed? ? nil : vehicles[participation.user_id]
        participation.vehicle_id = vehicle_id
        participation.seat = vehicle_id && seats[participation.user_id]
        participation.drove = vehicle_id.present? && participation.seat == 0
      end

      leader = crew.find { |p| p.leader? && p.vehicle_id && p.seat.to_i > 1 }
      return unless leader

      passenger = crew.find { |p| p != leader && p.vehicle_id == leader.vehicle_id && p.seat == 1 }
      passenger.seat = leader.seat if passenger
      leader.seat = 1
    end

    # Everyone in a vehicle has a seat in it, one person per seat, and a vehicle in the workshop can't be put on
    # a call-out (unless it already was). Only checked for what changed, so old call-outs can still be edited.
    def vehicles_are_fine
      changed = crew.select { |p| p.vehicle && (p.new_record? || p.vehicle_id_changed? || p.seat_changed?) }
      changed.reject { |p| p.seat&.between?(0, p.vehicle.seats - 1) }.map(&:vehicle).uniq.each do |vehicle|
        errors.add(:base, "Vælg en plads til alle i #{vehicle.name} (den har #{vehicle.seats} pladser)")
      end
      crew.select(&:vehicle).select(&:seat).group_by { |p| [ p.vehicle, p.seat ] }.each do |(vehicle, _), people|
        errors.add(:base, "To personer sidder på samme plads i #{vehicle.name}") if people.size > 1
      end
      changed.select { |p| p.vehicle.workshop? && p.vehicle_id_changed? }.map(&:vehicle).uniq.each do |vehicle|
        errors.add(:base, "#{vehicle.name} er på værksted og kan ikke vælges")
      end
    end

    # The database allows one person per seat and one driver per vehicle. When people swap seats or vehicles,
    # the old places must be emptied first, or the database refuses it for a moment. So everyone who moves is
    # taken out of their seat in the database before saving, and then saved in their new seat.
    def free_seats
      moving = incident_participations.select do |p|
        p.persisted? && (p.marked_for_destruction? || p.vehicle_id_changed? || p.seat_changed? || p.drove_changed?)
      end
      return if moving.empty?

      IncidentParticipation.where(id: moving.map(&:id)).update_all(seat: nil, drove: false)
      moving.reject(&:marked_for_destruction?).each do |p|
        p.seat_will_change!
        p.drove_will_change!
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
