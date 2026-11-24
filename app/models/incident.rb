class Incident < ApplicationRecord
  def self.ransackable_attributes(auth_object = nil)
    %w[incident_number incident_description address occurred_at compensation vejle_incident_number]
  end

  def self.ransackable_associations(auth_object = nil)
    %w[users]
  end

  # autosave: the crew picked on the form is saved together with the call-out (see assign_crew).
  has_many :incident_participations, dependent: :destroy, autosave: true
  has_many :users, through: :incident_participations

  validates :compensation, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :incident_description, length: { maximum: 200 }
  validates :address, length: { maximum: 200 }
  validates :vejle_incident_number, length: { maximum: 50 }
  validate :number_unique_within_year
  validate :pin_in_denmark
  validate :crew_has_a_team_leader, if: :crew_assigned?
  before_validation :assign_number, on: :create
  before_save :step_down_old_leader

  # The next free number in a year: the highest number used that year + 1, so 1 on the first call-out of a new year.
  # incident_number is text, so it is turned into a number first (anything that isn't a digit is ignored).
  def self.next_number_for(year)
    highest = where(occurred_at: Time.zone.local(year).all_year)
              .maximum(Arel.sql("CAST(NULLIF(regexp_replace(incident_number, '[^0-9]', '', 'g'), '') AS integer)"))
    highest.to_i + 1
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

  # The crew from the form: { user_id => "deployed" | "driver" | "not_deployed" } and who was team leader.
  # People not in the list are taken off the call-out. Nothing is saved until the call-out is saved.
  def assign_crew(roles, leader_id)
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
    order = %w[leader deployed driver not_deployed]
    crew.sort_by { |p| [ order.index(p.role), p.user.name ] }
  end

  def total_hours
    crew.sum(&:hours)
  end

  private
    def crew_assigned?
      @crew_assigned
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
