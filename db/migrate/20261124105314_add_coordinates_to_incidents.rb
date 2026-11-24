class AddCoordinatesToIncidents < ActiveRecord::Migration[8.1]
  # Where the call-out was, as the pin on the map: latitude (breddegrad) and longitude (længdegrad).
  # 6 decimals is about 10 cm, more than enough. Both are empty for call-outs without a pin.
  def change
    add_column :incidents, :latitude, :decimal, precision: 9, scale: 6
    add_column :incidents, :longitude, :decimal, precision: 9, scale: 6
  end
end
