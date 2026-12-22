# When the first vehicle left the station (Afgang) and when it got there (Ankomst). Udkald is occurred_at.
class AddDepartureAndArrivalToIncidents < ActiveRecord::Migration[8.1]
  def change
    add_column :incidents, :departed_at, :time
    add_column :incidents, :arrived_at, :time
  end
end
