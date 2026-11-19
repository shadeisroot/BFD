class MakeIncidentNumberUniquePerYear < ActiveRecord::Migration[8.1]
  # Call-out numbers start over at 1 every year, so the same number may be used once per year.
  # occurred_at is stored in UTC, so the year is taken in Danish time: a call-out at 00:30 on
  # 1 January belongs to the new year, even though it is still 31 December in UTC.
  YEAR = "((EXTRACT(YEAR FROM ((occurred_at AT TIME ZONE 'UTC') AT TIME ZONE 'Europe/Copenhagen')))::integer)"

  def up
    remove_index :incidents, :incident_number
    add_index :incidents, "incident_number, #{YEAR}", unique: true, name: "index_incidents_on_number_and_year"
  end

  def down
    remove_index :incidents, name: "index_incidents_on_number_and_year"
    add_index :incidents, :incident_number, unique: true
  end
end
