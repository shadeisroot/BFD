import { Controller } from "@hotwired/stimulus"
import { stationMap, escapeHtml, L } from "lib/maps"

// Udrykningskort (app/views/incident_maps/show.html.erb).
// Draws one pin per place: a dot for one call-out, a bigger pin with the count when several were at the same place.
// Red = the last 30 days, grey = older. Tapping a pin lists its call-outs; tapping a call-out in the list finds it on the map.
//
// places = [[call-out, call-out, …], …], one array per place, newest first (made by incident_map_places_json in Ruby).
export default class extends Controller {
  static targets = [ "map", "row" ]
  static values = { station: Object, places: Array, period: String }

  connect() {
    this.map = stationMap(this.mapTarget, this.stationValue, { zoom: 13 })
    this.markers = new Map() // call-out id -> the marker of its place

    // Older places first, so the newest pins are drawn on top.
    const places = [ ...this.placesValue ].reverse()
    places.forEach(place => this.addPlace(place))

    this.centerOnStation()
  }

  disconnect() {
    // Turbo keeps old pages around, so the map is removed when you leave, or you'd get two maps.
    this.map?.remove()
  }

  // A call-out in the list was tapped: fly to its pin and open it, with that call-out highlighted.
  select(event) {
    const id = Number(event.currentTarget.dataset.incidentId)
    const marker = this.markers.get(id)
    if (!marker) return

    this.highlightRows([ id ])
    marker.setPopupContent(this.popup(marker.place, id))
    this.map.flyTo(marker.getLatLng(), Math.max(this.map.getZoom(), 15), { duration: 0.5 })
    marker.openPopup()
  }

  // Private

  // The station is always in the middle. The map zooms out just far enough to show all of the period's pins
  // around it (with the station in the middle, the farthest pin decides the zoom). Without pins it stays at the start zoom.
  centerOnStation() {
    const station = L.latLng(this.stationValue.lat, this.stationValue.lng)
    if (!this.placesValue.length) return

    // Each pin mirrored through the station gives bounds with the station exactly in the middle.
    const bounds = L.latLngBounds([ station ])
    this.placesValue.forEach(([ { lat, lng } ]) => {
      bounds.extend([ lat, lng ])
      bounds.extend([ 2 * station.lat - lat, 2 * station.lng - lng ])
    })
    const zoom = Math.min(this.map.getBoundsZoom(bounds, false, L.point(80, 80)), 15)
    this.map.setView(station, zoom)
  }

  addPlace(place) {
    const recent = place.some(c => c.recent)
    const many = place.length > 1
    const size = many ? (recent ? 30 : 28) : (recent ? 20 : 16)
    const classes = [ "map-pin", recent && "is-new", many && "is-many" ].filter(Boolean).join(" ")

    const marker = L.marker([ place[0].lat, place[0].lng ], {
      icon: L.divIcon({ className: "", html: `<div class="${classes}">${many ? place.length : ""}</div>`,
                        iconSize: [ size, size ], iconAnchor: [ size / 2, size / 2 ], popupAnchor: [ 0, -size / 2 ] }),
      title: many ? `${place.length} udrykninger her` : `Udrykning ${place[0].number}`,
      zIndexOffset: many ? 500 : 0,
      keyboard: true
    }).bindPopup(this.popup(place)).addTo(this.map)

    marker.place = place
    // Tapping the pin itself highlights all its call-outs in the list.
    marker.on("click", () => {
      marker.setPopupContent(this.popup(place))
      this.highlightRows(place.map(c => c.id))
    })
    place.forEach(c => this.markers.set(c.id, marker))
  }

  highlightRows(ids) {
    this.rowTargets.forEach(row => {
      const on = ids.includes(Number(row.dataset.incidentId))
      row.setAttribute("aria-current", on)
      if (on && ids.length === 1) row.scrollIntoView({ block: "nearest" })
    })
  }

  // The box that opens on a pin. One call-out: its details. Several: all of them, newest first.
  popup(place, selectedId = null) {
    const role = c => c.my_role ? ` · din rolle: <b class="text-red-700">${escapeHtml(c.my_role)}</b>` : ""

    if (place.length === 1) {
      const c = place[0]
      return `
        <div class="text-sm font-extrabold text-slate-900">Udrykning ${escapeHtml(c.number)}</div>
        <div class="mb-1.5 text-xs tabular-nums text-slate-500">${escapeHtml(c.date)} kl. ${escapeHtml(c.time)}</div>
        <div class="font-semibold text-slate-900">${escapeHtml(c.description) || "Ingen beskrivelse"}</div>
        <div>${escapeHtml(c.address) || "Ingen adresse"}</div>
        <div class="mt-1.5 text-xs text-slate-500">${c.leader ? `Holdleder: ${escapeHtml(c.leader)} · ` : ""}${c.crew} ${c.crew === 1 ? "person" : "personer"}${role(c)}</div>
        <a href="${escapeHtml(c.url)}" class="mt-2 inline-block">Åbn udrykning ›</a>`
    }

    return `
      <div class="text-sm font-extrabold text-slate-900">${place.length} udrykninger her</div>
      <div class="text-xs text-slate-500">${escapeHtml(place[0].address) || "Ingen adresse"} · i ${escapeHtml(this.periodValue)}</div>
      <div class="mt-2 flex max-h-56 flex-col gap-1.5 overflow-y-auto">
        ${place.map(c => `
          <div class="grid grid-cols-[2.4rem_minmax(0,1fr)] gap-2 rounded-lg px-2 py-1.5 ${c.id === selectedId ? "bg-red-50" : "bg-slate-50"}">
            <span class="font-extrabold tabular-nums text-slate-900">${escapeHtml(c.number)}</span>
            <span class="min-w-0">
              <b class="block font-semibold text-slate-900">${escapeHtml(c.description) || "Ingen beskrivelse"}</b>
              <small class="block text-[11.5px] tabular-nums text-slate-500">${escapeHtml(c.date)} kl. ${escapeHtml(c.time)}${role(c)}</small>
              <a href="${escapeHtml(c.url)}" class="text-xs">Åbn ›</a>
            </span>
          </div>`).join("")}
      </div>`
  }
}
