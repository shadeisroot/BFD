json.extract! user, :id, :name, :phone, :email, :date_of_birth, :start_date, :radio_number, :team_id, :crew_number, :created_at, :updated_at
json.address user.address if Current.user.can_see_address_of?(user) # members only get their own address
json.url user_url(user, format: :json)
