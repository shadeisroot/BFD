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

  # Everyone who can be on a call-out, for steps 3 and 4 on the form:
  # { id => { name:, initials:, avatar: (team color classes), team:, leads: (can be holdleder) } }
  def crew_people
    @crew_people ||= User.where.not(role: :admin).includes(:team).order(:name).to_h do |user|
      [ user.id, { name: user.name, initials: user.initials, avatar: team_color(user.team, :avatar), team: user.team&.name, leads: user.team_leader? } ]
    end
  end

  # What step 3 on the call-out form ("Hvem var i hvilket køretøj?") needs, as JSON for vehicle_seats_controller.js:
  # - vehicles: the vehicles you can pick: those in service, plus one in the workshop that's already on this call-out
  # - seats:    who sits where now, { user_id => { vehicle: id, seat: 0 (driver) / 1 (passenger) / 2 … } }
  def vehicle_step_data(incident)
    used_here = incident.crew.filter_map(&:vehicle_id)
    vehicles = Vehicle.ordered.select { |vehicle| vehicle.in_service? || vehicle.id.in?(used_here) }.map do |vehicle|
      { id: vehicle.id, name: vehicle.name, callsign: vehicle.callsign, seats: vehicle.seats, workshop: vehicle.workshop? }
    end
    seats = incident.crew.select(&:vehicle_id).to_h { |p| [ p.user_id, { vehicle: p.vehicle_id, seat: p.seat } ] }

    { vehicles: vehicles, seats: seats }
  end

  # When someone was there on a call-out with swaps: "Hele udrykningen", "Til kl. 02:30", "Til kl. 00:30 og fra kl. 04:30".
  def stints_label(stints)
    stints.map do |stint|
      if stint.from && stint.to then "kl. #{stint.from}–#{stint.to}"
      elsif stint.from then "fra kl. #{stint.from}"
      elsif stint.to   then "til kl. #{stint.to}"
      else "hele udrykningen"
      end
    end.join(" og ").upcase_first
  end

  # How many crew badges a row on the call-out list shows before "+2".
  CREW_BADGES = 4

  # Who was on a call-out, for the call-out list: small round badges in the team colors (holdleder first),
  # "+2" for the rest, and "5 personer". Hovering a badge shows the name and role.
  # When the search matches someone on the crew, their name is shown instead of the count, with the match marked.
  def crew_badges(incident, term)
    crew = incident.crew_in_order
    return tag.span("Ingen deltagere", class: "text-[13px] text-slate-400") if crew.empty?

    badge = "h-7 w-7 text-[10px] font-semibold ring-2 ring-white"
    badges = crew.first(CREW_BADGES).map do |p|
      avatar_tag(p.user, badge, title: "#{p.user.name} · #{p.role_label}")
    end
    badges << tag.span("+#{crew.size - CREW_BADGES}", class: [ "grid place-items-center rounded-full", badge, "bg-slate-100 text-slate-600" ]) if crew.size > CREW_BADGES

    term = term.to_s.strip
    match = term.present? && crew.find { |p| p.user.name.downcase.include?(term.downcase) }
    label = if match
      highlight(match.user.name, term, highlighter: '<mark class="rounded-sm bg-red-50 px-0.5 text-red-700">\1</mark>')
    else
      count_label(crew.size, "person", "personer")
    end

    safe_join([ tag.span(safe_join(badges), class: "flex flex-none -space-x-1"),
                tag.span(label, class: "min-w-0 truncate text-[13px] tabular-nums text-slate-500") ])
  end
end
