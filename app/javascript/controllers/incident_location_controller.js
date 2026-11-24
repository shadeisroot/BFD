import { Controller } from "@hotwired/stimulus"
import { stationMap, L } from "lib/maps"

// The map on a single call-out's page (app/views/incidents/_location_map.html.erb).
// Read-only: the call-out's pin in the middle, close up. The station is on the map too,
// and "Vis stationen" flies there. The pin is moved on the edit page, not here.
export default class extends Controller {
  static values = { station: Object, lat: Number, lng: Number, title: String }

  connect() {
    this.map = stationMap(this.element, this.stationValue)

    const icon = L.divIcon({ className: "", html: '<div class="map-pin is-picked"></div>', iconSize: [ 22, 22 ], iconAnchor: [ 11, 11 ] })
    L.marker([ this.latValue, this.lngValue ], { icon, keyboard: false, title: this.titleValue }).addTo(this.map)
    this.map.setView([ this.latValue, this.lngValue ], 15)
  }

  disconnect() {
    // Turbo keeps old pages around, so the map is removed when you leave, or you'd get two maps.
    this.map?.remove()
  }
}
