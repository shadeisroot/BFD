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
end
