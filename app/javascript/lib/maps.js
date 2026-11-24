import L from "leaflet"

// Shared by the two maps: the "Sted" card on the call-out form (location_picker_controller.js)
// and Udrykningskort (incident_map_controller.js).

// A map with OpenStreetMap's tiles, starting around the station, with the station pin and a "Vis stationen" button.
// station = { name, address, lat, lng, icon } (icon = the URL of the red BFC emblem)
export function stationMap(element, station, { zoom = 12 } = {}) {
  const map = L.map(element).setView([station.lat, station.lng], zoom)

  // OpenStreetMap's tiles are free for a small site like this, but the credit must stay visible.
  L.tileLayer("https://tile.openstreetmap.org/{z}/{x}/{y}.png", {
    maxZoom: 19,
    attribution: '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a>'
  }).addTo(map)

  // The station: drawn on top of everything, so call-out pins never hide it.
  const icon = L.divIcon({
    className: "", iconSize: [32, 32], iconAnchor: [16, 16], popupAnchor: [0, -18],
    html: `<div class="map-station"><img src="${escapeHtml(station.icon)}" alt=""><span>Stationen</span></div>`
  })
  L.marker([station.lat, station.lng], { icon, zIndexOffset: 1000, title: station.name, keyboard: true })
    .bindPopup(`<b class="text-slate-900">${escapeHtml(station.name)}</b><br>${escapeHtml(station.address)}`)
    .addTo(map)

  const StationButton = L.Control.extend({
    options: { position: "topright" },
    onAdd() {
      const button = L.DomUtil.create("button", "map-button")
      button.type = "button"
      button.innerHTML = `<img src="${escapeHtml(station.icon)}" alt="">Vis stationen`
      L.DomEvent.disableClickPropagation(button)
      button.addEventListener("click", () => map.flyTo([station.lat, station.lng], 15, { duration: 0.6 }))
      return button
    }
  })
  map.addControl(new StationButton())

  return map
}

// Text from the database or the address service goes into Leaflet popups as HTML, so it is escaped first.
export function escapeHtml(text) {
  return String(text ?? "").replace(/[&<>"']/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" })[c])
}

export { L }
