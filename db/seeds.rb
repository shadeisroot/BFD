# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).
#
# Example:
#
#   ["Action", "Comedy", "Drama", "Horror"].each do |genre_name|
#     MovieGenre.find_or_create_by!(name: genre_name)
#   end

# Made-up data for trying out the app. It has easy passwords, so in production it is only loaded when asked for,
# on a site that is just for showing the app:  DEMO_DATA=1 bin/rails db:seed
if Rails.env.development? || ENV["DEMO_DATA"] == "1"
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
    [ "Mette Kjær Sørensen", "Kirkevej 14, 7080 Børkop", "1" ],
    [ "Jonas Holm Pedersen", "Søndergade 3, 7080 Børkop", "1" ],
    [ "Ahmad Rahimi", "Ringvej 88, 7000 Fredericia", "2" ],
    [ "Line Bach", "Strandvejen 7, 7080 Børkop", "2" ],
    [ "Søren Madsen", "Bakkedraget 21, 7080 Børkop", "3" ],
    [ "Ida Thomsen", nil, nil ],
    [ "Kasper Lund", "Nørregade 41, 7080 Børkop", "1" ],
    [ "Camilla Friis Jensen", "Bygaden 9, 7080 Børkop", "3" ],
    [ "Rasmus Olsen", "Skovvej 12, 8721 Daugård", "4" ],
    [ "Anne-Sofie Nielsen", "Granvej 5, 7000 Fredericia", "2" ],
    [ "Mikkel Bertelsen", "Møllevej 30, 7080 Børkop", "4" ],
    [ "Fatima Hassan", "Engvej 2, 7080 Børkop", "3" ],
    [ "Thomas Brandt Kristensen", "Lyngbakken 17, 7080 Børkop", "1" ],
    [ "Louise Dam", nil, "4" ],
    [ "Peter Skov Andersen", "Vestervang 64, 7080 Børkop", "2" ],
    [ "Nikolaj Vestergaard", "Kærvej 3, 7100 Vejle", nil ],
    [ "Sara Holm", "Stationsvej 22, 7080 Børkop", "3" ],
    [ "Emil Rasmussen", "Fasanvej 8, 7000 Fredericia", "1" ],
    [ "Julie Mortensen", "Birkevej 11, 7080 Børkop", "4" ],
    [ "Henrik Poulsen", "Ahornvej 4, 7080 Børkop", "2" ],
    [ "Maja Krogh", "Tranevej 16, 7080 Børkop", "1" ],
    [ "Oskar Dahl", "Hybenvej 3, 7080 Børkop", "1" ],
    [ "Nina Winther", "Søndergade 52, 7080 Børkop", "1" ],
    [ "Victor Lauridsen", "Ringvej 14, 7000 Fredericia", "2" ],
    [ "Freja Lind", "Egevej 27, 7080 Børkop", "2" ],
    [ "Anton Juhl", "Møllevej 8, 7080 Børkop", "2" ],
    [ "Yusuf Demir", "Lærkevej 19, 7080 Børkop", "3" ],
    [ "Cecilie Bruun", "Strandvejen 33, 7080 Børkop", "3" ],
    [ "Magnus Thorsen", "Bygaden 40, 7080 Børkop", "3" ],
    [ "Signe Overgaard", "Kirkevej 5, 7080 Børkop", "3" ],
    [ "Tobias Hedegaard", "Skovvej 21, 8721 Daugård", "4" ],
    [ "Amalie Frost", "Birkevej 2, 7080 Børkop", "4" ],
    [ "Lukas Bisgaard", "Engvej 13, 7080 Børkop", "4" ],
    [ "Karen Storm", "Fasanvej 30, 7000 Fredericia", "4" ]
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
    [ 151, [ 2026, 11, 6, 8, 12 ], "Automatisk brandalarm, 2. sal. Fejlalarm fra røgdetektor.", "Børkop", 1, "8734", %w[ahmad.rahimi line.bach] ],
    [ 150, [ 2026, 11, 5, 22, 41 ], "Brand i køkken, lejlighed 1. sal. Røg i opgang, ingen tilskadekomne.", "Børkop", 3, "8702", %w[mette.sorensen jonas.pedersen kasper.lund] ],
    [ 149, [ 2026, 11, 4, 16, 5 ], "Trafikuheld med to personbiler. Afspærring og opsamling af olie.", "E45 ved Børkop", 2, "8655", %w[soren.madsen camilla.jensen] ],
    [ 148, [ 2026, 11, 2, 3, 27 ], "Brand i halmstak ved landbrug.", "Gauerslund", 4, nil, %w[mette.sorensen rasmus.olsen mikkel.bertelsen julie.mortensen] ],
    [ 147, [ 2026, 11, 1, 11, 50 ], nil, "Brejning", 1, "8590", [] ]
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
    "Røg fra kælder", "Væltet træ over vej", "Brand i bil", "Assistance til ambulance", "Drukneulykke, Vejle Fjord",
    "Brand i skorsten", "Dyr i nød", "Vand i kælder efter skybrud", "Brand i affaldsrum", "Automatisk brandalarm, skole",
    "Brand i mark"
  ]
  # Where the call-outs were (Sted): mostly Børkop, where the station is, and the towns around it.
  places = [
    "Børkop", "Børkop", "Børkop", "Børkop", "Børkop", "Børkop", "Brejning", "Brejning",
    "Gauerslund", "Gauerslund", "Egeskov", "Daugård", "Mørkholt", "Fredericia", "Vejle", "E45 ved Børkop"
  ]
  # Only the dummy crew above (not accounts made by hand in the app), in a fixed order,
  # so the same "random" crew comes out on every run.
  # The first 20 only: the people added to the list later join the call-outs further down, so the rest stays as it was.
  crew_members = User.where(email: crew_emails.first(20)).where.not(team_id: nil).order(:id).to_a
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
      # The Vejle number (VB nr) has at most 4 digits. The same single draw as before, so the rest of the data stays the same.
      vejle_number = (1000 + rng.rand(30_000) % 9000).to_s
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
        address: places[rng.rand(places.size)].tap { rng.rand(1..90); rng.rand(6) }, # the two extra draws keep the rest of the made-up data as it was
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

  # Who sat where on the dummy call-outs: everyone who went out sits in the Autosprøjte with its driver.
  # From October 2026 (when the Vandtender came), call-outs with 4 or more going out send two of them in the Vandtender,
  # one of them driving. Ej indsat sit in no vehicle. Call-outs where someone already sits in a vehicle are skipped.
  Incident.includes(:incident_participations).order(:occurred_at, :id).each do |incident|
    crew = incident.incident_participations.to_a
    next if crew.any?(&:vehicle_id)

    going_out = crew.reject(&:not_deployed?).sort_by { |p| [ p.drove? ? 0 : 1, p.leader? ? 0 : 1, p.id ] }
    tender = incident.occurred_at >= Time.zone.local(2026, 10) && going_out.size >= 4 ? going_out.last(2) : []
    # Seats from the front: the driver in seat 0, the holdleder on the passenger seat (1), the rest behind.
    # In the Autosprøjte without a driver among the crew, seat 0 stays empty.
    [ [ autosproejte, going_out - tender ], [ vandtender, tender ] ].each do |vehicle, people|
      driver = people.find(&:drove?) || (people.first if vehicle == vandtender)
      leader = people.find { |p| p.leader? && p != driver }
      free = (1...vehicle.seats).reject { |n| n == 1 && leader }
      people.each do |p|
        seat = if p == driver then 0 elsif p == leader then 1 else free.shift end
        p.update!(vehicle: vehicle, seat: seat, drove: seat == 0)
      end
    end
  end

  # The people added to the crew later (number 21 and on) were on some of the old call-outs too:
  # each joins 20 to 60 of them, on a free seat in the Autosprøjte, or now and then as Ej indsat.
  old_callouts = Incident.where(occurred_at: ...Time.zone.local(2026, 11)).includes(:incident_participations).order(:occurred_at, :id).to_a
  User.where(email: crew_emails.drop(20)).order(:id).each do |user|
    next if user.incident_participations.exists?

    join_rng = Random.new(user.crew_number.to_i)
    old_callouts.sample(join_rng.rand(20..60), random: join_rng).each do |incident|
      taken = incident.incident_participations.select { |p| p.vehicle_id == autosproejte.id }.map(&:seat)
      seat = ((2...autosproejte.seats).to_a - taken).first
      if join_rng.rand(8).zero?
        incident.incident_participations.create!(user: user, role: :not_deployed)
      elsif seat
        incident.incident_participations.create!(user: user, vehicle: autosproejte, seat: seat)
      end
    end
  end

  # Two more vehicles: one that went out from November 2026, and one on værksted.
  mandskabsvogn = Vehicle.find_or_create_by!(name: "Mandskabsvogn") { |v| v.vehicle_type = "Mandskabsvogn"; v.plate = "EF 34 567"; v.callsign = "Vejle 1-3"; v.seats = 5 }
  Vehicle.find_or_create_by!(name: "Stigevogn") { |v| v.vehicle_type = "Stigevogn"; v.plate = "GH 45 678"; v.callsign = "Vejle 1-4"; v.seats = 3; v.status = :workshop }

  # Made-up call-outs from November and December 2026, several with afløsning (someone relieved along the way).
  #
  # vehicles:     who sat in each vehicle, from the front: the driver, the passenger seat, then the seats behind
  # not_deployed: Ej indsat
  # swaps:        [ clock, who went home, their hours, who took over (or nil), their hours ]
  # seats_after:  only when someone changed seats after a swap; otherwise the replacement gets the seat of the one who left
  latest_callouts = [
    { at: [ 11, 8, 19, 32 ], description: "Brand i skorsten, villa med stråtag", address: "Mørkholt", hours: 4, vejle_number: "8741",
      leader: "Line Bach", not_deployed: [ "Freja Lind" ],
      vehicles: { autosproejte => [ "Henrik Poulsen", "Line Bach", "Ahmad Rahimi", "Victor Lauridsen" ], vandtender => [ "Peter Skov Andersen", "Anton Juhl" ] } },
    { at: [ 11, 10, 7, 18 ], description: "Trafikuheld, bil i grøften", address: "Gauerslund", hours: 2, vejle_number: "8746",
      leader: "Mette Kjær Sørensen",
      vehicles: { autosproejte => [ "Jonas Holm Pedersen", "Mette Kjær Sørensen", "Kasper Lund", "Maja Krogh" ] } },
    { at: [ 11, 12, 23, 4 ], description: "Brand i container bag skole", address: "Børkop", hours: 2, vejle_number: "8752",
      leader: "Rasmus Olsen",
      vehicles: { autosproejte => [ "Tobias Hedegaard", "Rasmus Olsen", "Amalie Frost" ] } },
    { at: [ 11, 14, 13, 47 ], description: "Automatisk brandalarm, plejehjem. Madlavning.", address: "Børkop", hours: 1, vejle_number: "8755",
      leader: "Søren Madsen",
      vehicles: { autosproejte => [ "Yusuf Demir", "Søren Madsen", "Cecilie Bruun", "Magnus Thorsen" ] } },
    { at: [ 11, 17, 2, 36 ], description: "Brand i carport, spredning til villa", address: "Brejning", hours: 6, vejle_number: "8763",
      leader: "Mette Kjær Sørensen",
      vehicles: { autosproejte => [ "Kasper Lund", "Mette Kjær Sørensen", "Emil Rasmussen", "Oskar Dahl", "Nina Winther" ],
                  vandtender => [ "Thomas Brandt Kristensen", "Maja Krogh" ] },
      swaps: [ [ "06:00", "Emil Rasmussen", 4, "Signe Overgaard", 2 ], [ "06:00", "Nina Winther", 4, nil, nil ] ] },
    { at: [ 11, 19, 16, 55 ], description: "Oliespild på kørebane efter lastbil", address: "E45 ved Børkop", hours: 3, vejle_number: "8769",
      leader: "Line Bach",
      vehicles: { mandskabsvogn => [ "Anne-Sofie Nielsen", "Line Bach", "Freja Lind", "Victor Lauridsen" ] } },
    { at: [ 11, 21, 21, 10 ], description: "Assistance til ambulance, båret ned fra 3. sal", address: "Børkop", hours: 1, vejle_number: "8774",
      leader: "Rasmus Olsen", not_deployed: [ "Karen Storm" ],
      vehicles: { autosproejte => [ "Mikkel Bertelsen", "Rasmus Olsen", "Lukas Bisgaard" ] } },
    { at: [ 11, 24, 5, 22 ], description: "Røg fra kælder, etageejendom", address: "Fredericia", hours: 3, vejle_number: "8780",
      leader: "Søren Madsen",
      vehicles: { autosproejte => [ "Sara Holm", "Søren Madsen", "Fatima Hassan", "Yusuf Demir" ], vandtender => [ "Magnus Thorsen", "Signe Overgaard" ] } },
    { at: [ 11, 26, 15, 40 ], description: "Væltet træ over vej efter storm", address: "Egeskov", hours: 2, vejle_number: nil,
      leader: "Mette Kjær Sørensen",
      vehicles: { mandskabsvogn => [ "Thomas Brandt Kristensen", "Mette Kjær Sørensen", "Kasper Lund" ] } },
    { at: [ 11, 26, 17, 25 ], description: "Vand i kælder efter skybrud", address: "Børkop", hours: 3, vejle_number: "8788",
      leader: "Rasmus Olsen",
      vehicles: { autosproejte => [ "Julie Mortensen", "Rasmus Olsen", "Louise Dam", "Tobias Hedegaard" ] } },
    { at: [ 11, 29, 11, 8 ], description: "Trafikuheld med fastklemt person", address: "E45 ved Børkop", hours: 4, vejle_number: "8795",
      leader: "Line Bach", not_deployed: [ "Anton Juhl", "Ahmad Rahimi" ],
      vehicles: { autosproejte => [ "Peter Skov Andersen", "Line Bach", "Henrik Poulsen", "Anne-Sofie Nielsen", "Freja Lind" ], vandtender => [ "Victor Lauridsen" ] } },
    { at: [ 12, 1, 18, 50 ], description: "Brand i køkken, lejlighed", address: "Børkop", hours: 3, vejle_number: "8803",
      leader: "Mette Kjær Sørensen",
      vehicles: { autosproejte => [ "Emil Rasmussen", "Mette Kjær Sørensen", "Kasper Lund", "Nina Winther" ] } },
    { at: [ 12, 6, 0, 45 ], description: "Brand i bil på rasteplads", address: "E45 ved Børkop", hours: 2, vejle_number: "8821",
      leader: "Rasmus Olsen",
      vehicles: { autosproejte => [ "Lukas Bisgaard", "Rasmus Olsen", "Amalie Frost" ], vandtender => [ "Tobias Hedegaard", "Karen Storm" ] } },
    { at: [ 12, 12, 14, 30 ], description: "Dyr i nød, hest i mose", address: "Daugård", hours: 4, vejle_number: "8850",
      leader: "Mette Kjær Sørensen",
      vehicles: { mandskabsvogn => [ "Jonas Holm Pedersen", "Mette Kjær Sørensen", "Oskar Dahl", "Kasper Lund" ] } },
    { at: [ 12, 15, 9, 12 ], description: "Automatisk brandalarm, fabrik. Fejlalarm.", address: "Børkop", hours: 1, vejle_number: "8866",
      leader: "Line Bach",
      vehicles: { autosproejte => [ "Ahmad Rahimi", "Line Bach", "Victor Lauridsen" ] } },
    { at: [ 12, 19, 22, 20 ], description: "Brand i affaldsrum, boligforening", address: "Vejle", hours: 2, vejle_number: "8889",
      leader: "Søren Madsen",
      vehicles: { autosproejte => [ "Cecilie Bruun", "Søren Madsen", "Signe Overgaard", "Fatima Hassan" ] } },
    # The whole team is relieved by another team.
    { at: [ 12, 4, 21, 15 ], description: "Brand i lagerbygning, kraftig røgudvikling", address: "Børkop", hours: 9, vejle_number: "8812",
      leader: "Mette Kjær Sørensen",
      vehicles: { autosproejte => [ "Jonas Holm Pedersen", "Mette Kjær Sørensen", "Kasper Lund", "Thomas Brandt Kristensen", "Emil Rasmussen" ] },
      swaps: [
        [ "02:00", "Mette Kjær Sørensen", 5, "Rasmus Olsen", 4 ],
        [ "02:00", "Jonas Holm Pedersen", 5, "Mikkel Bertelsen", 4 ],
        [ "02:00", "Kasper Lund", 5, "Camilla Friis Jensen", 4 ],
        [ "02:00", "Thomas Brandt Kristensen", 5, "Julie Mortensen", 4 ],
        [ "02:00", "Emil Rasmussen", 5, "Louise Dam", 4 ]
      ] },
    { at: [ 12, 7, 10, 5 ], description: "Automatisk brandalarm, skole. Fejlalarm.", address: "Brejning", hours: 1, vejle_number: "8829",
      leader: "Søren Madsen",
      vehicles: { autosproejte => [ "Fatima Hassan", "Søren Madsen", "Sara Holm" ] } },
    # Two of four leave for a birthday. The driver is one of them, so Henrik, who stays, drives from then on.
    { at: [ 12, 10, 16, 40 ], description: "Brand i lade, efterslukning til midnat", address: "Gauerslund", hours: 7, vejle_number: "8841",
      leader: "Line Bach",
      vehicles: { autosproejte => [ "Anne-Sofie Nielsen", "Line Bach", "Peter Skov Andersen", "Henrik Poulsen" ] },
      swaps: [
        [ "19:00", "Anne-Sofie Nielsen", 3, "Fatima Hassan", 5 ],
        [ "19:00", "Peter Skov Andersen", 3, "Sara Holm", 5 ]
      ],
      seats_after: { "19:00" => { autosproejte => [ "Henrik Poulsen", "Line Bach", "Sara Holm", "Fatima Hassan" ] } } },
    { at: [ 12, 13, 7, 50 ], description: "Trafikuheld med to personbiler, glat vej", address: "E45 ved Børkop", hours: 3, vejle_number: "8856",
      leader: "Rasmus Olsen", not_deployed: [ "Louise Dam" ],
      vehicles: { autosproejte => [ "Mikkel Bertelsen", "Rasmus Olsen", "Camilla Friis Jensen" ], vandtender => [ "Julie Mortensen", "Jonas Holm Pedersen" ] } },
    # Sara goes home to sleep and comes back, Thomas goes home without a replacement, and Nikolaj (Ej indsat) goes home early.
    { at: [ 12, 16, 3, 20 ], description: "Brand i halmstak ved landbrug", address: "Egeskov", hours: 10, vejle_number: "8870",
      leader: "Søren Madsen", not_deployed: [ "Nikolaj Vestergaard" ],
      vehicles: { autosproejte => [ "Fatima Hassan", "Søren Madsen", "Sara Holm", "Thomas Brandt Kristensen" ] },
      swaps: [
        [ "05:00", "Nikolaj Vestergaard", 2, nil, nil ],
        [ "06:30", "Sara Holm", 3, "Emil Rasmussen", 4 ],
        [ "10:00", "Emil Rasmussen", 4, "Sara Holm", 3 ],
        [ "10:00", "Thomas Brandt Kristensen", 7, nil, nil ]
      ] },
    # Only the holdleder is relieved.
    { at: [ 12, 18, 14, 25 ], description: "Gasudslip i villa, afspærring af vej", address: "Mørkholt", hours: 6, vejle_number: nil,
      leader: "Rasmus Olsen",
      vehicles: { autosproejte => [ "Camilla Friis Jensen", "Rasmus Olsen", "Louise Dam" ], vandtender => [ "Mikkel Bertelsen", "Julie Mortensen" ] },
      swaps: [ [ "17:30", "Rasmus Olsen", 3, "Line Bach", 3 ] ] },
    { at: [ 12, 20, 18, 10 ], description: "Brand i adventskrans, slukket ved ankomst", address: "Børkop", hours: 2, vejle_number: "8893",
      leader: "Mette Kjær Sørensen",
      vehicles: { autosproejte => [ "Kasper Lund", "Mette Kjær Sørensen", "Emil Rasmussen" ] } }
  ]

  person = User.where.not(role: :admin).order(id: :desc).pluck(:name, :id).to_h # with the same name twice, the first one made
  # { vehicle => [ driver, passenger … ] } as [ user_id, vehicle_id, seat ] for each person.
  seating = ->(vehicles) { vehicles.flat_map { |vehicle, people| people.each_with_index.map { |who, seat| [ person.fetch(who), vehicle.id, seat ] } } }

  latest_callouts.each do |callout|
    occurred_at = Time.zone.local(2026, *callout[:at])
    # The number comes from the model: the next free one that year. They are put in date order below.
    Incident.find_or_create_by!(occurred_at: occurred_at, incident_description: callout[:description]) do |incident|
      places = seating.(callout[:vehicles])
      roles = places.to_h { |user_id, _, _| [ user_id, "deployed" ] }
      callout.fetch(:not_deployed, []).each { |who| roles[person.fetch(who)] = "not_deployed" }

      incident.assign_attributes(address: callout[:address], compensation: callout[:hours], vejle_incident_number: callout[:vejle_number])
      incident.assign_crew(
        roles, person.fetch(callout[:leader]),
        vehicles: places.to_h { |user_id, vehicle_id, _| [ user_id, vehicle_id ] },
        seats: places.to_h { |user_id, _, seat| [ user_id, seat ] },
        swaps: callout.fetch(:swaps, []).map do |clock, out, out_hours, into, in_hours|
          { clock: clock, out_user_id: person.fetch(out), out_hours: out_hours, in_user_id: into && person.fetch(into), in_hours: in_hours }
        end,
        seats_after: callout.fetch(:seats_after, {}).transform_values { |vehicles| seating.(vehicles).to_h { |user_id, vehicle_id, seat| [ user_id, "#{vehicle_id}:#{seat}" ] } }
      )
    end
  end

  # Numbers follow the dates. The call-outs after number 151 above are renumbered when some were added in between.
  # First to numbers nobody uses, because a number may only be used once a year.
  after_151 = Incident.where(occurred_at: Time.zone.local(2026).all_year, incident_number: 152..).order(:occurred_at, :id).to_a
  if after_151.map(&:incident_number) != (152...152 + after_151.size).to_a
    Incident.transaction do
      [ 100_152, 152 ].each { |first| after_151.each.with_index(first) { |incident, number| incident.update_columns(incident_number: number) } }
    end
  end

  # Afgang a few minutes after Udkald, and Ankomst a little later. About 1 in 10 has none, as when nobody wrote them down.
  Incident.where(departed_at: nil, arrived_at: nil).where.not(incident_description: [ nil, "" ]).find_each do |incident|
    time_rng = Random.new(incident.occurred_at.to_i)
    next if time_rng.rand(10).zero?

    departed_at = incident.occurred_at + time_rng.rand(3..7).minutes
    arrived_at = departed_at + time_rng.rand(4..16).minutes
    incident.update!(departed_at: departed_at.strftime("%H:%M"), arrived_at: arrived_at.strftime("%H:%M"))
  end

  # A category for every call-out without one, from words in its description (first match wins), so the most used
  # categories show as buttons on the call-out form. Ids from IncidentCategoriesHelper.
  categories = {
    /brandalarm/i => 14, /fastklemt/i => 72, /trafikuheld/i => 2, /halmstak/i => 28, /mark/i => 75, /skorsten/i => 13,
    /container/i => 36, /carport/i => 116, /skur/i => 7, /lejlighed/i => 55, /villa/i => 11, /lade|landbrug/i => 20, /lagerbygning/i => 30,
    /gas/i => 63, /vand i kælder/i => 89, /røg fra kælder/i => 39, /olie/i => 18, /drukne/i => 62, /ambulance/i => 126,
    /bil/i => 10, /træ|dyr/i => 54, /brand/i => 15
  }
  Incident.where(category_id: nil).find_each do |incident|
    id = categories.find { |pattern, _| pattern.match?(incident.incident_description.to_s) }&.last
    incident.update_columns(category_id: id) if id
  end

  # Dummy drills: title, type, start, hours long, place, leader. Everyone takes every drill and gets its length,
  # rounded up, as hours (Drill#hours), unless they have their own date below.
  [
    [ "Røgdykning i lejlighed", "smoke_diving", [ 2026, 11, 17, 18, 30 ], 2.5, "Øvelsestårnet, stationen", "mette.sorensen" ],
    [ "Førstehjælp og hjertestarter", "first_aid", [ 2026, 11, 24, 18, 0 ], 2.5, "Mødelokalet, stationen", "camilla.jensen" ],
    [ "Frigørelse ved trafikuheld", "extrication", [ 2026, 12, 3, 9, 0 ], 5, "Øvelsespladsen, Gauerslund", "soren.madsen" ],
    [ "Holdøvelse, Hold 1", "team", [ 2026, 12, 8, 19, 0 ], 2.5, "Stationen", nil ],
    [ "Pumpe og vandforsyning", "water", [ 2026, 11, 3, 18, 30 ], 2.5, "Brejning Lystbådehavn", "rasmus.olsen" ],
    [ "Røgdykning, bevidstløs person", "smoke_diving", [ 2026, 10, 20, 18, 30 ], 2.5, "Øvelsestårnet, stationen", "mette.sorensen" ],
    [ "Frigørelse, bil på siden", "extrication", [ 2026, 10, 6, 9, 0 ], 5, "Øvelsespladsen, Gauerslund", "soren.madsen" ],
    [ "Røgdykkerøvelse i containeren", "smoke_diving", [ 2027, 1, 14, 19, 0 ], 2.5, "Brandstationen, Industrivej 41, Børkop", "mette.sorensen" ]
  ].each do |title, type, start, hours, place, leader|
    held_at = Time.zone.local(*start)
    Drill.find_or_create_by!(title: title, held_at: held_at) do |drill|
      drill.drill_type = type
      drill.ends_at = held_at + hours.hours
      drill.location = place
      drill.leader = User.find_by(email: seed_email.(leader)) if leader
    end
  end

  # A drill on the second Tuesday of every month that has none above, from January 2025 to June 2027.
  regular_drills = [
    [ "Røgdykning med termisk kamera", "smoke_diving", "Øvelsestårnet, stationen", "mette.sorensen", "To hold ad gangen. Husk eget udstyr." ],
    [ "Hjertestarter og HLR", "first_aid", "Mødelokalet, stationen", "camilla.jensen", "Årlig opfriskning for alle." ],
    [ "Frigørelse, tung redning", "extrication", "Øvelsespladsen, Gauerslund", "soren.madsen", "Vi klipper to biler. Fuldt udstyr." ],
    [ "Vandforsyning fra åbent vand", "water", "Brejning Lystbådehavn", "rasmus.olsen", "Opstilling af pumpe og lange slangeveje." ],
    [ "Holdøvelse, indsatsledelse", "team", "Stationen", "line.bach", "Gennemgang af de seneste udrykninger." ],
    [ "Eftersøgning i røgfyldt kælder", "smoke_diving", "Brandstationen, Industrivej 41, Børkop", "mette.sorensen", nil ],
    [ "Overfladeredning", "water", "Vejle Fjord, Brejning", "rasmus.olsen", "Husk tørdragt og skiftetøj." ]
  ]
  months = (0...30).map { |n| Date.new(2025, 1, 1) >> n }
  months -= [ Date.new(2026, 10, 1), Date.new(2026, 11, 1), Date.new(2026, 12, 1), Date.new(2027, 1, 1) ]
  months.each_with_index do |month, i|
    title, type, place, leader, description = regular_drills[i % regular_drills.size]
    tuesday = month + (2 - month.wday) % 7 + 7
    held_at = Time.zone.local(tuesday.year, tuesday.month, tuesday.day, 18, 30)
    drill = Drill.find_or_create_by!(title: title, held_at: held_at) do |d|
      d.assign_attributes(drill_type: type, ends_at: held_at + 2.5.hours, location: place, leader: User.find_by(email: seed_email.(leader)), description: description)
    end
    next if drill.attendances.exists?

    # One is fritaget, and two took it with another station the week after.
    exempt, *moved = drill.crew.order(:id).to_a.sample(3, random: Random.new(i))
    drill.attendances.create!(user: exempt, status: :exempt)
    moved.each do |user|
      drill.attendances.build(user: user, status: :moved, held_at: held_at + 1.week, location: "Fredericia Brandstation").save!(validate: false)
    end
  end

  # Own dates on drills (DrillAttendance): title of the drill, person, status, own date, place, note.
  # Sara and Kasper (the medlem login) didn't come to Holdøvelse and must pick a new date; on the January drill two take it another day and one is fritaget.
  [
    [ "Holdøvelse, Hold 1", "sara.holm", :no_show, nil, nil, nil ],
    [ "Holdøvelse, Hold 1", "kasper.lund", :no_show, nil, nil, nil ],
    [ "Frigørelse ved trafikuheld", "thomas.kristensen", :moved, [ 2026, 12, 10, 18, 0 ], "Fredericia Brandstation", "Med Fredericias hold" ],
    [ "Røgdykkerøvelse i containeren", "emil.rasmussen", :moved, [ 2027, 1, 28, 19, 0 ], "Brandstationen", nil ],
    [ "Røgdykkerøvelse i containeren", "line.bach", :moved, [ 2027, 2, 4, 18, 30 ], "Fredericia Brandstation", "Med Fredericias hold" ],
    [ "Røgdykkerøvelse i containeren", "kasper.lund", :exempt, nil, nil, nil ]
  ].each do |title, person, status, held_at, place, note|
    user = User.find_by(email: seed_email.(person))
    next unless user

    attendance = DrillAttendance.find_or_initialize_by(drill: Drill.find_by!(title: title), user: user)
    attendance.assign_attributes(status: status, held_at: held_at && Time.zone.local(*held_at), location: place, note: note)
    attendance.save!(validate: false) # a past own date is fine in the seeds
  end

  # Andre timer: some of each type every month from January 2025 to December 2026.
  # [ type, day of the month, every how many months, how many people, hours, descriptions that take turns ]
  everyone = User.where(email: crew_emails).order(:id).to_a
  kasper = User.find_by!(email: seed_email.("kasper.lund"))
  [
    [ "Møde", 3, 1, :leaders, 2, [ "Holdledermøde" ] ],
    [ "Møde", 10, 3, 14, 2, [ "Personalemøde", "Medarbejdermøde om vagtplan" ] ],
    [ "Trim", 6, 1, 5, 1, [ "Styrketræning på stationen", "Løbetur, 5 km", "Cirkeltræning" ] ],
    [ "Trim", 18, 1, 4, 1, [ "Svømning, Vejle", "Styrketræning på stationen" ] ],
    [ "Vedligehold", 12, 1, 3, 2, [ "Eftersyn af Autosprøjte", "Kontrol af røgdykkerapparater", "Vask og klargøring af køretøjer", "Slangevask og optælling" ] ],
    [ "Kørsel", 9, 2, 2, 2, [ "Afhentning af udstyr, Vejle", "Autosprøjte til syn, Fredericia" ] ],
    [ "Kursus", 15, 3, 4, 7, [ "Røgdykkerkursus, Vejle", "Førstehjælpskursus, dag 1", "Kørekort C, teori", "Holdlederkursus, dag 1" ] ],
    [ "Andet", 20, 4, 6, 3, [ "Åbent hus på stationen", "Skolebesøg, 3. klasse", "Brandvagt ved byfest" ] ]
  ].each do |kind, day, every, size, hours, descriptions|
    (0...24).step(every).each_with_index do |n, turn|
      date = (Date.new(2025, 1, 1) >> n) + (day - 1)
      TimeEntry.find_or_create_by!(kind: kind, occurred_on: date, description: descriptions[turn % descriptions.size]) do |entry|
        there = size == :leaders ? team_leaders : everyone.sample(size, random: Random.new(date.jd))
        there |= [ kasper ] if kind == "Trim"
        entry.created_by = there.find(&:team_leader?) || team_leaders.first
        entry.people = there.select { |user| user.start_date <= date }.to_h { |user| [ user.id, hours ] }
      end
    end
  end
end
