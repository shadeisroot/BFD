json.extract! user, :id, :name, :address, :phone, :email, :date_of_birth, :start_date, :radio_number, :team_id, :crew_number, :created_at, :updated_at
json.url user_url(user, format: :json)
