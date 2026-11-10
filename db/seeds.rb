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
  User.find_or_create_by!(email: "admin@admin.dk") do |user|
    user.name = "Admin"
    user.password = "admin"
  end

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
end
