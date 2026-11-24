# The fire station, in one place. Shown as the BFC emblem on every map,
# and the maps start around it. Change it here if the station moves.
module Station
  NAME = "BFC brandstation".freeze
  ADDRESS = "Industrivej 41, 7080 Børkop".freeze
  LATITUDE = 55.64022
  LONGITUDE = 9.66901

  # For the maps' JavaScript.
  def self.to_map
    { name: NAME, address: ADDRESS, lat: LATITUDE, lng: LONGITUDE }
  end
end
