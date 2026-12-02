module IncidentsHelper
  # The month a call-out is in, e.g. [2026, 11], or nil without a date. Used for the month headings on the list.
  def incident_month(incident)
    time = incident.occurred_at
    [ time.year, time.month ] if time
  end

  # "nov", "okt", "maj" for the date block.
  def short_month_name(time)
    PeriodsHelper::MONTH_NAMES[time.month - 1].first(3)
  end

  # What step 3 on the call-out form ("Hvem var i hvilket køretøj?") needs, as JSON for vehicle_seats_controller.js:
  # - people:   everyone who can be on a call-out, { id => { name:, initials:, avatar: (team color classes) } }
  # - vehicles: the vehicles you can pick: those in service, plus one in the workshop that's already on this call-out
  # - seats:    who sits where now, { user_id => { vehicle: id, seat: 0 (driver) / 1 (passenger) / 2 … } }
  def vehicle_step_data(incident)
    people = User.where.not(role: :admin).includes(:team).order(:name).to_h do |user|
      [ user.id, { name: user.name, initials: user.name.split.values_at(0, -1).uniq.map { |w| w[0] }.join.upcase,
                   avatar: team_color(user.team, :avatar) } ]
    end
    used_here = incident.crew.filter_map(&:vehicle_id)
    vehicles = Vehicle.ordered.select { |vehicle| vehicle.in_service? || vehicle.id.in?(used_here) }.map do |vehicle|
      { id: vehicle.id, name: vehicle.name, callsign: vehicle.callsign, seats: vehicle.seats, workshop: vehicle.workshop? }
    end
    seats = incident.crew.select(&:vehicle_id).to_h { |p| [ p.user_id, { vehicle: p.vehicle_id, seat: p.seat } ] }

    { people: people, vehicles: vehicles, seats: seats }
  end

  MAX_SHOWN = 3

  def participants_line(incident, term)
    users = incident.users.sort_by(&:name)
    return if users.empty?

    term = term.to_s.strip.downcase
    matched, others = term.present? ? users.partition { |u| u.name.downcase.include?(term) } : [ [], users ]

    shown = (matched + others).first(MAX_SHOWN)
    rest = users.size - shown.size

    name = shown.map do |user|
      matched.include?(user) ? tag.span(user.name, class: "font-semibold text-red-700") : user.name
    end

    tag.span(
      safe_join([ safe_join(name, ", "), (" +#{rest}" if rest > 0) ]),
      title: users.map(&:name).join(", ")
    )
  end
end
