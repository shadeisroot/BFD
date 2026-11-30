# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).
#
# Example:
#
#   ["Action", "Comedy", "Drama", "Horror"].each do |genre_name|
#     MovieGenre.find_or_create_by!(name: genre_name)
#   end

# Dev-only admin login (never created in production)
if Rails.env.development?
  admin = User.find_or_create_by!(email: "admin@admin.dk") do |user|
    user.name = "Admin"
    user.password = "admin"
  end
  # Set outside the block too, so an admin user that already exists also becomes admin.
  admin.admin! unless admin.admin?

  # The four teams (Hold), each with the color it has always had in the app.
  teams = { "1" => "red", "2" => "sky", "3" => "emerald", "4" => "amber" }.to_h do |number, color|
    [ number, Team.find_or_create_by!(name: "Hold #{number}") { |team| team.color = color } ]
  end

  # Dummy crew so the pages have something to show. All made up. The last value is the team.
  crew = [
    [ "Mette Kjær Sørensen", "Vestergade 14, 8600 Silkeborg", "1" ],
    [ "Jonas Holm Pedersen", "Søndergade 3, 8600 Silkeborg", "1" ],
    [ "Ahmad Rahimi", "Ringvej 88, 8620 Kjellerup", "2" ],
    [ "Line Bach", "Kirkevej 7, 8653 Them", "2" ],
    [ "Søren Madsen", "Bakkedraget 21, 8600 Silkeborg", "3" ],
    [ "Ida Thomsen", nil, nil ],
    [ "Kasper Lund", "Nørregade 41, 8600 Silkeborg", "1" ],
    [ "Camilla Friis Jensen", "Borgergade 9, 8600 Silkeborg", "3" ],
    [ "Rasmus Olsen", "Skovvej 12, 8653 Them", "4" ],
    [ "Anne-Sofie Nielsen", "Granvej 5, 8620 Kjellerup", "2" ],
    [ "Mikkel Bertelsen", "Åhave Parkvej 30, 8600 Silkeborg", "4" ],
    [ "Fatima Hassan", "Toldbodvej 2, 8600 Silkeborg", "3" ],
    [ "Thomas Brandt Kristensen", "Lyngbakken 17, 8600 Silkeborg", "1" ],
    [ "Louise Dam", nil, "4" ],
    [ "Peter Skov Andersen", "Hvinningdalvej 64, 8600 Silkeborg", "2" ],
    [ "Nikolaj Vestergaard", "Engesvangvej 3, 7442 Engesvang", nil ],
    [ "Sara Holm", "Kongensgade 22, 8600 Silkeborg", "3" ],
    [ "Emil Rasmussen", "Fasanvej 8, 8620 Kjellerup", "1" ],
    [ "Julie Mortensen", "Stadion Allé 11, 8600 Silkeborg", "4" ],
    [ "Henrik Poulsen", "Gødvad Bakke 4, 8600 Silkeborg", "2" ]
  ]
  # Easy logins for showing the app, like admin@admin.dk. They are two real people from the crew, both on Hold 1,
  # so the pages show their own call-outs, hours and team:
  #   medlem@medlem.dk / medlem           Kasper Lund, Medlem
  #   holdleder@holdleder.dk / holdleder  Mette Kjær Sørensen, Holdleder
  # Everyone else logs in as first.last@example.dk with the password "password".
  demo_logins = { "kasper.lund" => [ "medlem@medlem.dk", "medlem" ], "mette.sorensen" => [ "holdleder@holdleder.dk", "holdleder" ] }
  seed_email = ->(key) { demo_logins.dig(key, 0) || "#{key}@example.dk" }

  crew_emails = []
  crew.each_with_index do |(name, address, team), i|
    key = "#{name.split.first.downcase.tr('æøå', 'eoa')}.#{name.split.last.downcase.tr('æøå', 'eoa')}"
    email = seed_email.(key)
    crew_emails << email
    # A database seeded before the easy logins has the person as first.last@example.dk: move them over, so they aren't made twice.
    User.find_by(email: "#{key}@example.dk")&.update!(email: email) if email != "#{key}@example.dk"
    User.find_or_create_by!(email: email) do |user|
      user.name = name
      user.password = "password"
      user.address = address
      user.phone = format("+45 %02d %02d %02d %02d", 20 + i, (i * 7) % 100, (i * 13) % 100, (i * 31) % 100)
      user.date_of_birth = Date.new(1970 + (i * 3) % 32, 1 + i % 12, 1 + (i * 5) % 28)
      user.radio_number = (2200 + i * 4).to_s unless i % 7 == 5
      user.team = teams[team]
      user.crew_number = (100 + i * 3).to_s
    end
  end

  # The easy logins always have their easy password, also when the person was already there.
  demo_logins.each_value { |email, password| User.find_by!(email: email).update!(password: password) }

  # Start dates (Startdato) spread over the years, so the Forside has jubilæer to show. Two land in December 2026:
  # Søren Madsen's 25 years and Line Bach's 10 years. Only the seeded crew is touched.
  starts = { "soren.madsen" => Date.new(2001, 12, 1), "line.bach" => Date.new(2016, 12, 14) }
  User.where(email: crew_emails).order(:id).each_with_index do |user, i|
    user.update!(start_date: starts.fetch(user.email.split("@").first) { Date.new(1995 + (i * 7) % 30, 1 + (i * 5) % 12, 1 + (i * 11) % 28) })
  end

  # One team leader per team to start with (a team may have several: everyone on it with the Holdleder role).
  # Everyone else stays a member (the default).
  %w[mette.sorensen line.bach soren.madsen rasmus.olsen].each do |name|
    User.find_by!(email: seed_email.(name)).team_leader!
  end

  # Dummy incidents. compensation is hours.
  [
    [ 151, [ 2026, 11, 6, 8, 12 ], "Automatisk brandalarm, 2. sal. Fejlalarm fra røgdetektor.", "Papirfabrikken 20, 8600 Silkeborg", 1, "26-118734", %w[ahmad.rahimi line.bach] ],
    [ 150, [ 2026, 11, 5, 22, 41 ], "Brand i køkken, lejlighed 1. sal. Røg i opgang, ingen tilskadekomne.", "Vestergade 14, 8600 Silkeborg", 3, "26-118702", %w[mette.sorensen jonas.pedersen kasper.lund] ],
    [ 149, [ 2026, 11, 4, 16, 5 ], "Trafikuheld med to personbiler. Afspærring og opsamling af olie.", "Viborgvej ved afkørsel 9", 2, "26-118655", %w[soren.madsen camilla.jensen] ],
    [ 148, [ 2026, 11, 2, 3, 27 ], "Brand i halmstak ved landbrug.", "Skovvej 41, 8653 Them", 4, nil, %w[mette.sorensen rasmus.olsen mikkel.bertelsen julie.mortensen] ],
    [ 147, [ 2026, 11, 1, 11, 50 ], nil, "Søndergade 3, 8600 Silkeborg", 1, "26-118590", [] ]
  ].each do |number, occurred_at, description, address, hours, vejle_number, participants|
    Incident.find_or_create_by!(incident_number: number) do |incident|
      incident.occurred_at = Time.zone.local(*occurred_at)
      incident.incident_description = description
      incident.address = address
      incident.compensation = hours
      incident.vejle_incident_number = vejle_number
      incident.users = User.where(email: participants.map { |name| seed_email.(name) })
    end
  end

  # Lots of made-up call-outs from January 2025 to the end of October 2026, so the scoreboard,
  # Løndata and the call-out list have something to show for many months and years.
  # Numbers start over at 1 every year, like the real ones: 2025 runs 1-180, and 2026 runs 1-146,
  # so the 5 real-looking call-outs above (147-151 in November 2026) follow straight on.
  # Random.new(2025) always gives the same "random" numbers, so running the seeds again gives the same data,
  # and find_or_create_by! on number + time means nothing is created twice.
  rng = Random.new(2025)
  descriptions = [
    "Automatisk brandalarm, fejlalarm", "Brand i køkken, lejlighed", "Trafikuheld med personbil", "Brand i container",
    "Gasudslip i villa", "Brand i skur", "Oliespild på kørebane", "Trafikuheld med fastklemt person", "Brand i halmstak",
    "Røg fra kælder", "Væltet træ over vej", "Brand i bil", "Assistance til ambulance", "Drukneulykke, Silkeborg Langsø",
    "Brand i skorsten", "Dyr i nød", "Vand i kælder efter skybrud", "Brand i affaldsrum", "Automatisk brandalarm, skole",
    "Brand i mark"
  ]
  streets = [
    "Vestergade", "Søndergade", "Nørregade", "Borgergade", "Viborgvej", "Skovvej", "Fredensgade", "Christian 8.s Vej",
    "Østergade", "Torvet", "Papirfabrikken", "Drewsensvej", "Hostrupsgade", "Århusvej", "Gødvadvej", "Frijsendalvej"
  ]
  towns = [ "8600 Silkeborg", "8600 Silkeborg", "8600 Silkeborg", "8653 Them", "8620 Kjellerup", "7442 Engesvang" ]
  # Only the dummy crew above (not accounts made by hand in the app), in a fixed order,
  # so the same "random" crew comes out on every run.
  crew_members = User.where(email: crew_emails).where.not(team_id: nil).order(:id).to_a
  # Some people go out more than others, so the scoreboard isn't a flat line.
  weights = crew_members.each_with_index.to_h { |user, i| [ user.id, 1 + (i * 7 % 5) ] }

  # How many call-outs each year, and the last day they can happen on.
  years = { 2025 => [ 180, Date.new(2025, 12, 31) ], 2026 => [ 146, Date.new(2026, 10, 31) ] }

  years.each do |year, (count, last_day)|
    days = (last_day - Date.new(year, 1, 1)).to_i

    # First make all the call-outs for the year. All random values are drawn every time,
    # also when the call-out already exists, so a second run gives exactly the same data.
    callouts = Array.new(count) do
      occurred_at = Time.zone.local(year, 1, 1) + rng.rand(days + 1).days + rng.rand(24).hours + rng.rand(60).minutes
      vejle_number = format("%02d-%06d", year % 100, 100_000 + rng.rand(30_000))
      vejle_number = nil if rng.rand(6).zero?

      # 2 to 7 people, picked with the weights above.
      picked = []
      rng.rand(2..7).times do
        pool = crew_members.reject { |user| picked.include?(user) }
        total = pool.sum { |user| weights[user.id] }
        roll = rng.rand(total)
        picked << pool.find { |user| (roll -= weights[user.id]).negative? }
      end

      { occurred_at: occurred_at,
        description: descriptions[rng.rand(descriptions.size)],
        address: "#{streets[rng.rand(streets.size)]} #{rng.rand(1..90)}, #{towns[rng.rand(towns.size)]}",
        hours: rng.rand(1..5),
        vejle_number: vejle_number,
        users: picked }
    end

    # Then number them 1, 2, 3 ... in date order, like a real station does through the year.
    callouts.sort_by { |c| c[:occurred_at] }.each.with_index(1) do |c, number|
      Incident.find_or_create_by!(incident_number: number, occurred_at: c[:occurred_at]) do |incident|
        incident.incident_description = c[:description]
        incident.address = c[:address]
        incident.compensation = c[:hours]
        incident.vejle_incident_number = c[:vejle_number]
        incident.users = c[:users]
      end
    end
  end

  # Roles on the call-outs above. Everyone starts as Indsat; here each call-out gets
  # - a team leader: a team leader who was on it, or else one of the team leaders is added
  # - a driver, if there is anyone besides the leader (put in a vehicle below)
  # - about 1 in 4 call-outs also has someone who was Ej indsat
  # Call-outs that already have a leader are skipped, so running the seeds again changes nothing.
  team_leaders = User.team_leader.order(:id).to_a
  role_rng = Random.new(150)
  Incident.includes(incident_participations: :user).order(:occurred_at, :id).each do |incident|
    next if incident.incident_participations.any?(&:leader?)

    crew = incident.incident_participations.to_a
    leader = crew.select { |p| p.user.team_leader? }.sample(random: role_rng)
    leader ||= incident.incident_participations.create!(user: team_leaders.sample(random: role_rng))
    leader.update!(role: :leader)

    others = (crew - [ leader ]).shuffle(random: role_rng)
    others[0]&.update!(drove: true)
    others[1]&.update!(role: :not_deployed) if role_rng.rand(4).zero?
  end

  # Two example vehicles (the station's real ones are added on the Køretøjer page). The Vandtender is the new one.
  autosproejte = Vehicle.find_or_create_by!(name: "Autosprøjte") { |v| v.vehicle_type = "Sprøjte"; v.plate = "AB 12 345"; v.callsign = "Vejle 1-1"; v.seats = 6 }
  vandtender = Vehicle.find_or_create_by!(name: "Vandtender") { |v| v.vehicle_type = "Vandtender"; v.plate = "CD 67 890"; v.callsign = "Vejle 1-2"; v.seats = 2 }

  # Who sat in which vehicle on the dummy call-outs: everyone who went out sits in the Autosprøjte with its driver.
  # From October 2026 (when the Vandtender came), call-outs with 4 or more going out send two of them in the Vandtender,
  # one of them driving. Ej indsat sit in no vehicle. Call-outs where someone already sits in a vehicle are skipped.
  Incident.includes(:incident_participations).order(:occurred_at, :id).each do |incident|
    crew = incident.incident_participations.to_a
    next if crew.any?(&:vehicle_id)

    going_out = crew.reject(&:not_deployed?).sort_by { |p| [ p.drove? ? 0 : 1, p.id ] }
    tender = incident.occurred_at >= Time.zone.local(2026, 10) && going_out.size >= 4 ? going_out.last(2) : []
    going_out.each do |p|
      p.update!(vehicle: tender.include?(p) ? vandtender : autosproejte, drove: p.drove? || p == tender.first)
    end
  end

  # A pin on the map for every dummy call-out, for Udrykningskort. The station is in Børkop (see app/models/station.rb),
  # so the pins are spread around the towns near it. The dummy addresses are still made-up Silkeborg-area ones;
  # each of those towns is simply given a town near Børkop instead.
  # Automatic fire alarms often come from the same buildings, so they are put on two places,
  # which shows the pins with a count. Call-outs that already have a pin are left alone.
  pin_towns = {
    "8653 Them"      => [ 55.6638, 9.6697, 0.004, 0.008 ], # Brejning
    "8620 Kjellerup" => [ 55.7357, 9.7095, 0.004, 0.008 ], # Daugård
    "7442 Engesvang" => [ 55.6513, 9.6623, 0.003, 0.006 ]  # Gauerslund
  }
  pin_default = [ 55.6410, 9.6492, 0.008, 0.016 ] # Børkop
  alarm_places = { "skole" => [ 55.64330, 9.64460 ], "other" => [ 55.63905, 9.66420 ] }
  Incident.where(latitude: nil).find_each do |incident|
    pin_rng = Random.new(incident.id * 7919)
    description = incident.incident_description.to_s
    if description.start_with?("Automatisk brandalarm")
      lat, lng = alarm_places[description.include?("skole") ? "skole" : "other"]
    else
      lat, lng, dlat, dlng = pin_towns.find { |town, _| incident.address.to_s.include?(town) }&.last || pin_default
      lat += (pin_rng.rand * 2 - 1) * dlat
      lng += (pin_rng.rand * 2 - 1) * dlng
    end
    incident.update_columns(latitude: lat.round(6), longitude: lng.round(6))
  end

  # Dummy drills: title, type, start, hours long, place, leader. Every team attends every drill.
  [
    [ "Røgdykning i lejlighed", "smoke_diving", [ 2026, 11, 17, 18, 30 ], 2.5, "Øvelsestårnet, stationen", "mette.sorensen" ],
    [ "Førstehjælp og hjertestarter", "first_aid", [ 2026, 11, 24, 18, 0 ], 2.5, "Mødelokalet, stationen", "camilla.jensen" ],
    [ "Frigørelse ved trafikuheld", "extrication", [ 2026, 12, 3, 9, 0 ], 5, "Øvelsespladsen, Them", "soren.madsen" ],
    [ "Holdøvelse, Hold 1", "team", [ 2026, 12, 8, 19, 0 ], 2.5, "Stationen", nil ],
    [ "Pumpe og vandforsyning", "water", [ 2026, 11, 3, 18, 30 ], 2.5, "Silkeborg Langsø, ved roklubben", "rasmus.olsen" ],
    [ "Røgdykning, bevidstløs person", "smoke_diving", [ 2026, 10, 20, 18, 30 ], 2.5, "Øvelsestårnet, stationen", "mette.sorensen" ],
    [ "Frigørelse, bil på siden", "extrication", [ 2026, 10, 6, 9, 0 ], 5, "Øvelsespladsen, Them", "soren.madsen" ]
  ].each do |title, type, start, hours, place, leader|
    held_at = Time.zone.local(*start)
    Drill.find_or_create_by!(title: title, held_at: held_at) do |drill|
      drill.drill_type = type
      drill.ends_at = held_at + hours.hours
      drill.location = place
      drill.leader = User.find_by(email: seed_email.(leader)) if leader
    end
  end
end
