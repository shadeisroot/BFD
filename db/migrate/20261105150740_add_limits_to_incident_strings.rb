class AddLimitsToIncidentStrings < ActiveRecord::Migration[8.1]
  def up
    change_column :incidents, :incident_description, :string, limit: 200
    change_column :incidents, :address, :string, limit: 200
    change_column :incidents, :vejle_incident_number, :string, limit: 50
  end

  def down
    change_column :incidents, :incident_description, :string
    change_column :incidents, :address, :string
    change_column :incidents, :vejle_incident_number, :string
  end
end
