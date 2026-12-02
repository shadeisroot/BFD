# The maps were removed (the customer didn't need them), so the pin on each call-out goes too.
# The address stays. Going back adds the columns again, empty.
class RemoveLocationFromIncidents < ActiveRecord::Migration[8.1]
  def change
    remove_column :incidents, :latitude, :decimal, precision: 9, scale: 6
    remove_column :incidents, :longitude, :decimal, precision: 9, scale: 6
  end
end
