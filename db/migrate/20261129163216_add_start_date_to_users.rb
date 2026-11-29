# The day the person started in the fire brigade (Startdato). Used for jubilæer on the Forside.
# New users get today's date, and admin can change it (people moved over from the old system started earlier).
# Users who already exist get the day they were created here, so nobody is left without a date.
class AddStartDateToUsers < ActiveRecord::Migration[8.1]
  def up
    add_column :users, :start_date, :date
    execute "UPDATE users SET start_date = created_at::date"
    change_column_null :users, :start_date, false
    change_column_default :users, :start_date, -> { "CURRENT_DATE" }
  end

  def down
    remove_column :users, :start_date
  end
end
