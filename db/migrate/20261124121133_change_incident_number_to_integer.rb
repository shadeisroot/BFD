class ChangeIncidentNumberToInteger < ActiveRecord::Migration[8.1]
  # The call-out number was text, so 10 sorted before 9. As a whole number it sorts as a number.
  # Existing numbers are converted by keeping only their digits ("151" -> 151, "INC-7" -> 7); one with no digits becomes empty.
  # The "same number only once per year" index (index_incidents_on_number_and_year) is rebuilt by PostgreSQL by itself.
  def up
    change_column :incidents, :incident_number, :integer,
                  using: "NULLIF(regexp_replace(incident_number, '[^0-9]', '', 'g'), '')::integer"
  end

  def down
    change_column :incidents, :incident_number, :string, using: "incident_number::text"
  end
end
