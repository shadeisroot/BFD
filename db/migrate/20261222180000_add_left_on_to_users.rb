# Fratrådt: the day someone left. Their personal data is deleted then (User::Departure), so email and start date can be empty.
class AddLeftOnToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :left_on, :date
    change_column_null :users, :email, true
    change_column_null :users, :start_date, true
    # The database still refuses someone in the crew without them.
    add_check_constraint :users, "left_on IS NOT NULL OR (email IS NOT NULL AND start_date IS NOT NULL)", name: "crew_has_email_and_start_date"
  end
end
