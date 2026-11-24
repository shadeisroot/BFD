import { Controller } from "@hotwired/stimulus"
import { stationMap, L } from "lib/maps"

// The "Sted" card on the call-out form (app/views/incidents/_location.html.erb).
// Two ways to set where the call-out was:
// - type an address and press "Find på kort" (or Enter, or leave the field): the pin jumps there
// - click the map or drag the pin: the address is filled in, or suggested if you already typed one
// The pin is saved in two hidden fields, latitude and longitude. The address stays free text,
// because many call-outs have no real address (a field, a lake, "Viborgvej ved afkørsel 9").
//
// Addresses are looked up with OpenStreetMap's free Nominatim service. Its rules: at most one lookup
// a second, and no lookups while typing. So we only look up when asked, and wait if the last was too recent.
const NOMINATIM = "https://nominatim.openstreetmap.org"
// Prefer results around the station (left, top, right, bottom), but still allow the rest of Denmark.
const VIEWBOX = "9.45,55.80,9.90,55.52"
// Danish addresses use the post town for the postcode (7080 = Børkop), which OpenStreetMap doesn't always give.
const POST_TOWNS = {
  "7000": "Fredericia", "7080": "Børkop", "7100": "Vejle", "7120": "Vejle Øst", "7130": "Juelsminde",
  "7140": "Stouby", "7173": "Vonge", "7182": "Bredsten", "7183": "Randbøl", "7184": "Vandel",
  "8721": "Daugård", "8722": "Hedensted", "8723": "Løsning"
}

export default class extends Controller {
  static targets = [ "map", "address", "latitude", "longitude", "status", "coords", "clear", "hint", "findButton" ]
  static values = { station: Object }

  connect() {
    this.map = stationMap(this.mapTarget, this.stationValue)
    this.map.on("click", event => this.placePin(event.latlng.lat, event.latlng.lng, { lookUp: true }))
    this.lastLookup = 0
    this.lastQuery = this.addressTarget.value.trim()
    this.autoFilled = false

    // Editing a call-out that has a pin, or the form shown again after an error: show the saved pin.
    const lat = parseFloat(this.latitudeTarget.value)
    const lng = parseFloat(this.longitudeTarget.value)
    if (Number.isFinite(lat) && Number.isFinite(lng)) {
      this.placePin(lat, lng, { zoom: true })
      this.setStatus("info", "Pinnen er sat. Træk den for at flytte den.")
    } else {
      this.setStatus("info", "Skriv adressen og tryk Find på kort, eller klik på kortet.")
    }
  }

  disconnect() {
    // Turbo keeps old pages around, so the map is removed when you leave, or you'd get two maps.
    this.pending?.abort()
    this.map?.remove()
  }

  // Direction 1: address -> pin (the button, Enter, or leaving the field after changing it)
  async find() {
    const query = this.addressTarget.value.trim()
    this.lastQuery = query
    if (!query) return this.setStatus("warn", "Skriv en adresse først, eller klik på kortet.")

    this.setStatus("busy", `Søger efter "${query}" …`)
    this.findButtonTarget.disabled = true
    try {
      const [hit] = await this.nominatim(`/search?format=jsonv2&addressdetails=1&limit=1&countrycodes=dk&viewbox=${VIEWBOX}&q=${encodeURIComponent(query)}`)
      if (!hit) return this.setStatus("warn", "Adressen blev ikke fundet. Klik på kortet i stedet, så sætter du stedet selv.")

      this.placePin(+hit.lat, +hit.lon, { zoom: true })
      this.autoFilled = false
      this.setStatus("ok", `Fundet: ${this.danishAddress(hit.address) || hit.display_name}. Passer det ikke helt, så træk pinnen.`)
    } catch (error) {
      if (error.name !== "AbortError") this.setStatus("warn", "Adresseopslaget svarer ikke lige nu. Du kan sætte stedet ved at klikke på kortet, eller gemme uden.")
    } finally {
      this.findButtonTarget.disabled = false
    }
  }

  // Leaving the address field: look up, but only if the text changed since the last lookup.
  addressChanged() {
    const query = this.addressTarget.value.trim()
    if (query && query !== this.lastQuery) this.find()
  }

  // Typing in the field yourself means the map may no longer replace the address.
  addressTyped() {
    this.autoFilled = false
  }

  clearPin() {
    if (this.pin) this.map.removeLayer(this.pin)
    this.pin = null
    this.latitudeTarget.value = ""
    this.longitudeTarget.value = ""
    this.coordsTarget.textContent = "ingen pin"
    this.clearTarget.hidden = true
    this.hintTarget.hidden = false
    this.setStatus("info", "Pinnen er fjernet. Udrykningen kan stadig gemmes, den kommer bare ikke på kortet.")
  }

  // Private

  placePin(lat, lng, { zoom = false, lookUp = false } = {}) {
    if (!this.pin) {
      const icon = L.divIcon({ className: "", html: '<div class="map-pin is-picked"></div>', iconSize: [22, 22], iconAnchor: [11, 11] })
      this.pin = L.marker([lat, lng], { icon, draggable: true, keyboard: true, title: "Udrykningens sted" }).addTo(this.map)
      this.pin.on("dragend", () => {
        const { lat, lng } = this.pin.getLatLng()
        this.placePin(lat, lng, { lookUp: true })
      })
    } else {
      this.pin.setLatLng([lat, lng])
    }
    if (zoom) this.map.setView([lat, lng], 17)
    else this.map.panTo([lat, lng])

    this.latitudeTarget.value = lat.toFixed(6)
    this.longitudeTarget.value = lng.toFixed(6)
    this.coordsTarget.textContent = `${lat.toFixed(6)}, ${lng.toFixed(6)}`
    this.clearTarget.hidden = false
    this.hintTarget.hidden = true

    if (lookUp) this.reverse(lat, lng)
  }

  // Direction 2: pin -> address. Fills an empty field, otherwise only suggests, so your own text is never overwritten.
  async reverse(lat, lng) {
    this.setStatus("busy", "Finder adressen ved pinnen …")
    try {
      const hit = await this.nominatim(`/reverse?format=jsonv2&addressdetails=1&zoom=18&lat=${lat}&lon=${lng}`)
      const found = this.danishAddress(hit?.address)
      const typed = this.addressTarget.value.trim()

      if (!found) {
        this.setStatus("info", "Der er ingen adresse lige her (mark, skov, sø). Pinnen gemmes, og du kan skrive et stednavn i adressefeltet.")
      } else if (!typed || this.autoFilled) {
        this.useAddress(found)
      } else if (typed !== found) {
        this.setStatus("info", `Adressen ved pinnen er ${found}. Din tekst er ikke ændret.`, { label: "Brug den", run: () => this.useAddress(found) })
      } else {
        this.setStatus("ok", "Pinnen passer med adressen.")
      }
    } catch (error) {
      if (error.name !== "AbortError") this.setStatus("warn", "Kunne ikke finde adressen ved pinnen. Pinnen er sat og bliver gemt.")
    }
  }

  useAddress(address) {
    this.addressTarget.value = address
    this.lastQuery = address
    this.autoFilled = true
    this.setStatus("ok", `Adressen er udfyldt: ${address}.`)
  }

  async nominatim(path) {
    const wait = 1100 - (Date.now() - this.lastLookup)
    if (wait > 0) await new Promise(resolve => setTimeout(resolve, wait))
    this.lastLookup = Date.now()

    this.pending?.abort()
    this.pending = new AbortController()
    const response = await fetch(`${NOMINATIM}${path}&accept-language=da`, { signal: this.pending.signal })
    if (!response.ok) throw new Error(`Nominatim ${response.status}`)
    return response.json()
  }

  // "Vestergade 1, 7080 Børkop" from Nominatim's address parts.
  danishAddress(a) {
    if (!a) return null
    const street = [ a.road || a.pedestrian || a.footway || a.path, a.house_number ].filter(Boolean).join(" ")
    const town = [ a.postcode, POST_TOWNS[a.postcode] || a.town || a.city || a.village || a.hamlet || a.suburb || a.municipality ].filter(Boolean).join(" ")
    return [ street, town ].filter(Boolean).join(", ") || null
  }

  // The line under the address field. kind: ok (green), warn (yellow), busy/info (grey).
  // Built with textContent, because the text can come from the address service.
  setStatus(kind, text, action = null) {
    const styles = {
      ok: "bg-emerald-50 text-emerald-700",
      warn: "bg-amber-50 text-amber-800",
      busy: "bg-slate-50 text-slate-500 ring-1 ring-inset ring-slate-200",
      info: "bg-slate-50 text-slate-500 ring-1 ring-inset ring-slate-200"
    }
    this.statusTarget.className = `flex items-start gap-2 rounded-lg px-3 py-2 text-[13px] font-semibold ${styles[kind]}`
    const message = document.createElement("span")
    message.className = "min-w-0 flex-1"
    message.textContent = text
    this.statusTarget.replaceChildren(message)

    if (action) {
      const button = document.createElement("button")
      button.type = "button"
      button.className = "flex-none rounded-full bg-white px-2.5 py-0.5 text-[12.5px] font-bold text-slate-900 ring-1 ring-slate-900/10 cursor-pointer hover:bg-slate-50"
      button.textContent = action.label
      button.addEventListener("click", action.run)
      this.statusTarget.append(button)
    }
  }
}
