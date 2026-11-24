# For the maps (the "Sted" card on the call-out form and Udrykningskort).
module MapsHelper
  # The station for the maps' JavaScript, with the URL of the red BFC emblem used as its pin.
  def station_map_json
    Station.to_map.merge(icon: image_path("bfc-emblem-red.svg")).to_json
  end
end
