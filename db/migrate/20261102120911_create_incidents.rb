class CreateIncidents < ActiveRecord::Migration[8.1]
  def change
    create_table :incidents do |t|
      t.string :incident_number
      t.datetime :occured_at
      t.string :incident_description
      t.string :address
      t.integer :compensation
      t.string :vejle_incident_number

      t.timestamps
    end
    add_index :incidents, :incident_number, unique: true
  end
end
