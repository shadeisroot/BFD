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

  # Dummy crew so the pages have something to show. All made up.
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
  crew.each_with_index do |(name, address, team), i|
    email = "#{name.split.first.downcase.tr('æøå', 'eoa')}.#{name.split.last.downcase.tr('æøå', 'eoa')}@example.dk"
    User.find_or_create_by!(email: email) do |user|
      user.name = name
      user.password = "password"
      user.address = address
      user.phone = format("+45 %02d %02d %02d %02d", 20 + i, (i * 7) % 100, (i * 13) % 100, (i * 31) % 100)
      user.date_of_birth = Date.new(1970 + (i * 3) % 32, 1 + i % 12, 1 + (i * 5) % 28)
      user.radio_number = (2200 + i * 4).to_s unless i % 7 == 5
      user.team_number = team
      user.crew_number = (100 + i * 3).to_s
    end
  end

  # One team leader per team. Everyone else stays a member (the default).
  %w[mette.sorensen line.bach soren.madsen rasmus.olsen].each do |name|
    User.find_by!(email: "#{name}@example.dk").team_leader!
  end

  # Dummy incidents. compensation is hours.
  [
    [ "151", [ 2026, 11, 6, 8, 12 ], "Automatisk brandalarm, 2. sal. Fejlalarm fra røgdetektor.", "Papirfabrikken 20, 8600 Silkeborg", 1, "26-118734", %w[ahmad.rahimi line.bach] ],
    [ "150", [ 2026, 11, 5, 22, 41 ], "Brand i køkken, lejlighed 1. sal. Røg i opgang, ingen tilskadekomne.", "Vestergade 14, 8600 Silkeborg", 3, "26-118702", %w[mette.sorensen jonas.pedersen kasper.lund] ],
    [ "149", [ 2026, 11, 4, 16, 5 ], "Trafikuheld med to personbiler. Afspærring og opsamling af olie.", "Viborgvej ved afkørsel 9", 2, "26-118655", %w[soren.madsen camilla.jensen] ],
    [ "148", [ 2026, 11, 2, 3, 27 ], "Brand i halmstak ved landbrug.", "Skovvej 41, 8653 Them", 4, nil, %w[mette.sorensen rasmus.olsen mikkel.bertelsen julie.mortensen] ],
    [ "147", [ 2026, 11, 1, 11, 50 ], nil, "Søndergade 3, 8600 Silkeborg", 1, "26-118590", [] ]
  ].each do |number, occurred_at, description, address, hours, vejle_number, participants|
    Incident.find_or_create_by!(incident_number: number) do |incident|
      incident.occurred_at = Time.zone.local(*occurred_at)
      incident.incident_description = description
      incident.address = address
      incident.compensation = hours
      incident.vejle_incident_number = vejle_number
      incident.users = User.where(email: participants.map { |name| "#{name}@example.dk" })
    end
  end

  # Dummy drills: title, type, start, hours long, place, leader, team, signed up.
  # On drills that are over, everyone signed up is marked as attended.
  [
    [ "Røgdykning i lejlighed", "smoke_diving", [ 2026, 11, 17, 18, 30 ], 2.5, "Øvelsestårnet, stationen", "mette.sorensen", nil, %w[mette.sorensen jonas.pedersen ahmad.rahimi soren.madsen line.bach kasper.lund] ],
    [ "Førstehjælp og hjertestarter", "first_aid", [ 2026, 11, 24, 18, 0 ], 2.5, "Mødelokalet, stationen", "camilla.jensen", nil, %w[camilla.jensen line.bach julie.mortensen] ],
    [ "Frigørelse ved trafikuheld", "extrication", [ 2026, 12, 3, 9, 0 ], 5, "Øvelsespladsen, Them", "soren.madsen", nil, %w[soren.madsen kasper.lund rasmus.olsen mikkel.bertelsen] ],
    [ "Holdøvelse, Hold 1", "team", [ 2026, 12, 8, 19, 0 ], 2.5, "Stationen", nil, "1", %w[mette.sorensen jonas.pedersen kasper.lund emil.rasmussen] ],
    [ "Pumpe og vandforsyning", "water", [ 2026, 11, 3, 18, 30 ], 2.5, "Silkeborg Langsø, ved roklubben", "rasmus.olsen", nil, %w[rasmus.olsen mette.sorensen line.bach ahmad.rahimi] ],
    [ "Røgdykning, bevidstløs person", "smoke_diving", [ 2026, 10, 20, 18, 30 ], 2.5, "Øvelsestårnet, stationen", "mette.sorensen", nil, %w[mette.sorensen jonas.pedersen camilla.jensen] ],
    [ "Frigørelse, bil på siden", "extrication", [ 2026, 10, 6, 9, 0 ], 5, "Øvelsespladsen, Them", "soren.madsen", nil, %w[soren.madsen kasper.lund julie.mortensen mikkel.bertelsen] ]
  ].each do |title, type, start, hours, place, leader, team, signed_up|
    held_at = Time.zone.local(*start)
    Drill.find_or_create_by!(title: title, held_at: held_at) do |drill|
      drill.drill_type = type
      drill.ends_at = held_at + hours.hours
      drill.location = place
      drill.leader = User.find_by(email: "#{leader}@example.dk") if leader
      drill.team_number = team
      User.where(email: signed_up.map { |name| "#{name}@example.dk" }).each do |user|
        drill.drill_participations.build(user: user, attended: held_at < Time.current)
      end
    end
  end
end
