json.extract! user, :id, :name, :address, :phone, :email, :date_of_birth, :radio_number, :team_number, :crew_number, :created_at, :updated_at
json.url user_url(user, format: :json)
