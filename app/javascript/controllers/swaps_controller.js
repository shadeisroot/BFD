import { Controller } from "@hotwired/stimulus"
import { CrewTimeline } from "lib/crew_timeline"
import { escapeHtml, hiddenField, hoursText } from "lib/html"
import { pickedCrew } from "lib/picked_crew"
import { avatar, moveLeaderToFront, truckSeats } from "lib/truck"

// Step 4 on the call-out form: who was relieved along the way (app/views/incidents/_swaps.html.erb).
// - One line per person who went home: the time, their hours, who took over (or nobody) and their hours.
//   A new line copies the time and hours from the line before. The same person can go home and come back later.
// - The replacement's hours are worked out: what is left of the hours of the one who went home (8 − 2 = 6),
//   or 2 when they relieve an Ej indsat. Hours typed by hand stay until "Brug udregnet".
// - The replacement gets the seat of the one who left. "Byttede nogen plads?" shows the seats after each swap:
//   tap two seats (or a person without a seat, and then a seat) to swap them.
// - When the holdleder goes home, another holdleder must take over.
//
// Who was there and where they sat from the start comes from steps 1-3, and CrewTimeline works out the rest.
// This draws again when vehicle_seats_controller.js says something changed.
export default class extends Controller {
  static targets = [ "skip", "fields", "lines", "add", "seats", "hours" ]
  static values = { people: Object, rows: Array, seatsAfter: Object, vehicles: Array, notDeployedHours: Number }

  connect() {
    this.rows = this.rowsValue
    // Seats swapped by hand: clock -> { places, base } (see seatsAfter). The saved ones have no base until they are first drawn.
    this.swapped = new Map(Object.entries(this.seatsAfterValue).map(([ clock, places ]) =>
      [ clock, { places: new Map(Object.entries(places).map(([ id, place ]) => [ Number(id), place ])) } ]))
    this.open = new Map() // clock -> whether the seats are unfolded
    this.picked = null    // { clock, place, id }: the first of the two tapped
    this.form = this.element.closest("form")
    this.listeners = new AbortController()
    const on = (element, event, action) => element.addEventListener(event, action, { signal: this.listeners.signal })
    on(this.form, "vehicle-seats:changed", () => this.redraw())
    on(this.form, "input", () => this.redraw())
    on(this.element, "focusout", () => this.redraw())
    // Enter in a time field sends the form without leaving the field first.
    on(this.form, "submit", () => this.render())
    this.render()
  }

  disconnect() {
    this.listeners.abort()
  }

  // Actions

  // "+ Hvem tog hjem?": one person, or "all" for the whole crew.
  addRow(event) {
    const { value } = event.currentTarget
    if (!value) return

    const last = this.rows.at(-1)
    const row = (id, clock) => ({ clock, out_user_id: id, in_user_id: null, out_hours: last?.out_hours, in_hours: null })
    if (value === "all") {
      this.rows.push(...this.timeline.onSite.map(stint => row(stint.id, "")))
    } else {
      const stint = this.timeline.onSite.find(s => s.id === Number(value))
      // Someone who came in the last swap can't also leave in it, so that is a new time.
      this.rows.push(row(stint.id, last && stint.from !== last.clock ? last.clock : ""))
    }
    this.render()
  }

  removeRow(event) {
    this.rows = this.rows.filter(row => row !== this.rowOf(event))
    this.render()
  }

  // The time is only read here. The lines are sorted and drawn when the field is left, so typing isn't interrupted.
  setClock(event) {
    const row = this.rowOf(event)
    const old = row.clock
    const clock = event.currentTarget.value
    const sameTime = this.rows.filter(other => other.clock === old)
    // On "Hele holdet" the other lines without a time get the same one.
    const moving = old === "" ? sameTime : [ row ]
    moving.forEach(other => { other.clock = clock })
    // When everyone moves to the new time, their seats go with them.
    if (moving.length === sameTime.length) [ this.swapped, this.open ].forEach(map => rename(map, old, clock))
  }

  // The hours of the one who went home, typed on one line, also fill the lines that have none yet.
  setHours(event) {
    const { value } = event.currentTarget
    this.rowOf(event).out_hours = value
    this.rows.filter(row => (row.out_hours ?? "") === "").forEach(row => { row.out_hours = value })
    this.render()
  }

  // The replacement's hours, typed by hand: they stay, also when the other hours change.
  setReplacementHours(event) {
    const row = this.rowOf(event)
    row.in_hours = event.currentTarget.value
    row.in_edited = Number(row.in_hours) !== row.worked_out
    this.render()
  }

  useWorkedOut(event) {
    this.rowOf(event).in_edited = false
    this.render()
  }

  setReplacement(event) {
    Object.assign(this.rowOf(event), { in_user_id: Number(event.currentTarget.value) || null, in_hours: null, in_edited: false })
    this.render()
  }

  toggleSeats(event) {
    const { clock } = event.currentTarget.dataset
    this.open.set(clock, !this.open.get(clock))
    this.render()
  }

  resetSeats(event) {
    this.swapped.delete(event.currentTarget.dataset.clock)
    this.picked = null
    this.render()
  }

  // Two taps swap two seats, or put a person without a seat on one.
  tap(event) {
    const { clock, seat: place, personId } = event.currentTarget.dataset
    const tapped = { clock, place, id: Number(personId) || null }
    const first = this.picked
    if (first?.clock === clock && (first.place || place)) {
      this.picked = null
      if (first.place !== place) this.swapSeats(clock, first, tapped)
    } else {
      this.picked = tapped
    }
    this.render()
  }

  // Private

  rowOf(event) {
    return this.rows[event.currentTarget.dataset.row]
  }

  person(id) {
    return this.peopleValue[id]
  }

  // Seats

  swapSeats(clock, a, b) {
    const moment = this.timeline.moments.find(m => m.clock === clock)
    const places = new Map(moment.places)
    for (const [ { id }, { place } ] of [ [ a, b ], [ b, a ] ]) {
      if (id) place ? places.set(id, place) : places.delete(id)
    }
    moveLeaderToFront(places, moment.leader)
    this.swapped.set(clock, { places: renameKeys(places, stableIds(moment)), base: moment.base })
  }

  // For CrewTimeline: the seats swapped by hand after a swap, if any. They only count while the same people are there
  // on the same seats as when they were swapped (base); otherwise they are dropped.
  seatsAfter(moment) {
    const ids = stableIds(moment)
    const inOrder = places => moment.out.map(id => `${ids.get(id)}@${places.get(id)}`).sort().join(" ")
    moment.base = inOrder(moment.places)

    const swapped = this.swapped.get(moment.clock)
    if (!swapped) return
    if (!swapped.base) {
      // The saved seats, drawn for the first time. Nothing was swapped if they are the usual ones.
      if (inOrder(swapped.places) === moment.base) return void this.swapped.delete(moment.clock)
      Object.assign(swapped, { base: moment.base, places: renameKeys(swapped.places, ids) })
    }
    if (swapped.base !== moment.base) return void this.swapped.delete(moment.clock)

    return new Map(moment.out.filter(id => swapped.places.has(ids.get(id))).map(id => [ id, swapped.places.get(ids.get(id)) ]))
  }

  // Steps 1-3 as they are on the form right now.
  startCrew() {
    const compensation = this.form.elements["incident[compensation]"].value
    return pickedCrew(this.form).map(({ id, role }) => {
      const vehicle = this.form.elements[`incident[vehicles][${id}]`]?.value
      return { id, role, hours: role === "not_deployed" ? this.notDeployedHoursValue : compensation,
               place: vehicle && `${vehicle}:${this.form.elements[`incident[seats][${id}]`].value}` }
    })
  }

  // Drawing

  // Not while someone is typing a time in here: the field would be replaced under them.
  redraw() {
    requestAnimationFrame(() => {
      const active = document.activeElement
      if (active?.type !== "time" || !this.element.contains(active)) this.render()
    })
  }

  render() {
    // Wait until step 3 has written the seats.
    if (!this.form.querySelector("[data-vehicle-seats-target='fields'][data-ready]")) return

    const crew = this.startCrew()
    this.vehicles = this.vehiclesValue.filter(vehicle => crew.some(p => p.place?.startsWith(`${vehicle.id}:`)))
    this.timeline = new CrewTimeline({ crew, rows: this.rows, people: this.peopleValue, seatsAfter: moment => this.seatsAfter(moment),
                                       startedAt: this.form.elements["incident[occurred_at]"].value.split("T")[1] })
    this.rows = this.timeline.rows

    const totals = this.timeline.totals()
    this.skipTarget.hidden = this.rows.length > 0
    this.draw(this.linesTarget, this.linesHtml())
    this.draw(this.addTarget, this.addHtml())
    this.draw(this.seatsTarget, this.vehicles.length ? this.timeline.moments.map(moment => this.momentHtml(moment)).join("") : "")
    this.draw(this.hoursTarget, this.hoursHtml(totals))
    this.writeFields()
    this.correctStep2(totals)
  }

  // Only touches the page when something changed, and keeps the focus where it was.
  draw(target, html) {
    if (target.drawn === html) return
    const key = target.contains(document.activeElement) && document.activeElement.dataset.key
    target.innerHTML = html
    target.drawn = html
    if (key) target.querySelector(`[data-key="${CSS.escape(key)}"]`)?.focus()
  }

  // One row per line on a computer. On a phone the name comes first, then "Kl." and "Afløst af" below it.
  linesHtml() {
    if (!this.rows.length) return ""

    return `
      <div class="${COLUMNS} max-sm:hidden pb-1.5 text-xs font-bold text-slate-500"><span>Tog hjem</span><span>Kl.</span><span>Timer</span><span>Afløst af</span><span>Timer</span></div>
      ${this.rows.map((row, i) => this.lineHtml(row, i)).join("")}`
  }

  lineHtml(row, i) {
    const name = escapeHtml(this.person(row.out_user_id).name)
    const leader = row.role === "leader"
    const field = (key, action) => `data-row="${i}" data-key="${key}-${row.out_user_id}-${i}" data-action="change->swaps#${action}"`
    // An hours field with a small line under it: "af 8 timer", "8 − 2 = 6".
    const hours = (key, id, { classes, action, disabled = false, hint = "", workedOut = false }) => `
      <div class="${classes} min-w-0">
        <input type="number" required min="0" step="1" value="${row[key] ?? ""}" ${field(key, action)} ${disabled ? "disabled" : ""}
               aria-label="Timer for ${escapeHtml(this.person(id).name)}" class="${INPUT} ${workedOut ? WORKED_OUT : ""}">
        ${hint ? `<span class="mt-1 block text-[11.5px] leading-tight tabular-nums ${workedOut ? "text-sky-700" : "text-slate-500"}">${hint}</span>` : ""}
      </div>`
    const outHours = Number(row.out_hours) || 0
    const tooMany = !row.locked && outHours > row.share
    const replacement = row.in_user_id && escapeHtml(this.person(row.in_user_id).name)
    const option = ({ id, name, team }) => `<option value="${id}" ${id === row.in_user_id ? "selected" : ""}>${escapeHtml(team ? `${name} (${team})` : name)}</option>`

    return `
      <div class="${COLUMNS} border-t border-slate-100 py-2" data-swap-line>
        <b class="col-span-2 truncate pt-2 font-semibold text-slate-900 sm:col-span-1" title="${name}">${name}</b>
        <span class="${PHONE_LABEL} col-start-3 row-start-1">Timer</span>
        <span class="${PHONE_LABEL} row-start-2">Kl.</span>
        <input type="time" required value="${row.clock}" ${field("clock", "setClock")} aria-label="Hvad klokken var, da ${name} tog hjem"
               class="${INPUT} max-sm:col-start-2 max-sm:row-start-2">
        ${hours("out_hours", row.out_user_id, { classes: "max-sm:col-start-3 max-sm:row-start-2", action: "setHours", disabled: row.locked,
                                                 hint: row.locked ? "altid 2" : `af ${row.share}` })}
        <span class="${PHONE_LABEL} row-start-3">Afløst af</span>
        <select ${field("in", "setReplacement")} aria-label="Hvem afløste ${name}?" ${leader ? "required" : ""}
                class="${INPUT} col-start-2 row-start-3 sm:row-start-1 sm:col-start-4">
          <option value="">${leader ? "Vælg ny holdleder" : "Ingen afløser"}</option>
          ${row.choices.map(option).join("")}
        </select>
        ${row.in_user_id ? hours("in_hours", row.in_user_id, { classes: "col-start-3 row-start-3 sm:row-start-1 sm:col-start-5", action: "setReplacementHours",
                                                                disabled: row.locked, workedOut: !row.in_edited,
                                                                hint: row.in_edited ? "rettet" : (row.locked ? "Ej indsat" : `${row.share} − ${outHours}`) }) : ""}
        <button type="button" data-row="${i}" data-action="swaps#removeRow" aria-label="Fjern ${name} fra afløsningen"
                class="col-start-3 row-start-1 grid h-8 w-8 place-items-center justify-self-end rounded-full text-lg text-slate-400 hover:bg-slate-50 hover:text-red-600 cursor-pointer sm:col-start-6">×</button>
      </div>
      ${leader && !row.in_user_id ? `<p class="${NOTE}">Vælg den holdleder, der tog over.</p>` : ""}
      ${tooMany ? `<p class="${NOTE}">${name} havde kun ${hoursText(row.share)}.${replacement ? " Afløseren får 0." : ""}</p>` : ""}
      ${replacement && row.in_edited ? `
        <p class="pb-2 text-[13px] text-slate-600">Timerne for ${replacement} er rettet i hånden. Udregnet: ${hoursText(row.worked_out)}.
          <button type="button" data-row="${i}" data-action="swaps#useWorkedOut" class="font-semibold text-red-700 underline hover:text-red-800 cursor-pointer">Brug udregnet</button></p>` : ""}`
  }

  addHtml() {
    const people = this.timeline.onSite.map(({ id }) => ({ id, name: this.person(id).name })).sort((a, b) => a.name.localeCompare(b.name, "da"))
    return `
      <select data-action="change->swaps#addRow" data-key="add" aria-label="Tilføj en der tog hjem" autocomplete="off"
              class="max-w-full rounded-full border border-slate-300 bg-white py-2 pl-4 pr-3 font-bold text-slate-900 hover:border-red-500 focus:border-red-500 focus:outline-none focus:ring-4 focus:ring-red-500/10 cursor-pointer">
        <option value="">+ Hvem tog hjem?</option>
        ${people.map(p => `<option value="${p.id}">${escapeHtml(p.name)}</option>`).join("")}
        ${this.rows.length || people.length < 2 ? "" : '<option value="all">Hele holdet</option>'}
      </select>`
  }

  // "Byttede nogen plads kl. 02:30?", folded in. Opens by itself when nobody drives a vehicle any more.
  momentHtml(moment) {
    const { clock, places } = moment
    const taken = [ ...places.values() ]
    const undriven = this.vehicles.filter(v => !taken.includes(`${v.id}:0`) && taken.some(place => place.startsWith(`${v.id}:`)))
    if (undriven.length && !this.open.has(clock)) this.open.set(clock, true)
    const open = Boolean(this.open.get(clock))

    return `
      <div class="flex flex-col gap-3 border-t border-slate-100 pt-3" data-swap-seats="${clock}">
        <button type="button" data-clock="${clock}" data-key="open-${clock}" data-action="swaps#toggleSeats" aria-expanded="${open}"
                class="self-start font-semibold text-slate-600 hover:text-slate-900 cursor-pointer"><span aria-hidden="true">${open ? "▾" : "▸"}</span> Byttede nogen plads ${clock ? `kl. ${clock}` : "ved afløsningen"}?</button>
        ${open ? this.seatsHtml(moment, undriven) : ""}
      </div>`
  }

  seatsHtml({ clock, places, leader, out }, undriven) {
    const picked = this.picked?.clock === clock ? this.picked : null
    const attributes = key => `data-clock="${clock}" data-key="${key}-${clock}" data-action="swaps#tap"`
    const occupants = new Map([ ...places ].map(([ id, place ]) => [ place, id ]))
    const truck = vehicle => `
      <div class="flex min-w-0 flex-col gap-3 rounded-2xl bg-white p-4 ring-1 ring-slate-300">
        <b class="font-extrabold text-slate-900">${escapeHtml(vehicle.name)}</b>
        ${truckSeats(vehicle, { leader, attributes, person: id => this.person(id), occupant: seat => occupants.get(`${vehicle.id}:${seat}`),
                                selected: place => picked?.place === place })}
      </div>`
    const chip = id => `
      <button type="button" data-person-id="${id}" ${attributes(id)}
              class="inline-flex items-center gap-1.5 rounded-full py-1 pl-1 pr-3 font-semibold text-slate-800 ring-1 ring-inset cursor-pointer ${picked?.id === id ? "bg-red-50 ring-2 ring-red-500" : "bg-white ring-slate-200"}">
        ${avatar(this.person(id), "h-6 w-6 text-[9px]")}${escapeHtml(this.person(id).name)}
      </button>`
    const seatless = out.filter(id => !places.has(id))

    return `
      <span class="text-[13px] text-slate-500">Tryk på to pladser for at bytte dem.</span>
      <div class="grid items-start gap-3 sm:grid-cols-2">${this.vehicles.map(truck).join("")}</div>
      ${seatless.length ? `<div class="flex flex-wrap items-center gap-1.5"><span class="text-[13px] text-slate-500">Ikke i et køretøj:</span>${seatless.map(chip).join("")}</div>` : ""}
      ${undriven.map(v => `<p class="rounded-lg bg-amber-50 px-3 py-2 text-[13px] font-semibold text-amber-800">Ingen kører ${escapeHtml(v.name)} efter ${clock ? `kl. ${clock}` : "afløsningen"}. Sæt en på chaufførpladsen, hvis en anden tog over.</p>`).join("")}
      ${this.swapped.has(clock) ? `<button type="button" data-clock="${clock}" data-action="swaps#resetSeats" class="self-start text-[13px] font-semibold text-slate-500 hover:text-red-600 cursor-pointer">Nulstil pladserne</button>` : ""}`
  }

  // Everyone's hours, once a swap has changed them.
  hoursHtml(totals) {
    if (!this.rows.length) return ""

    return `
      <div class="flex flex-col gap-1 border-t-2 border-slate-200 pt-3">
        <h3 class="mb-1 font-bold text-slate-900">Timer</h3>
        ${totals.map(({ id, hours, when }) => `
          <div class="flex items-baseline justify-between gap-3 rounded-lg px-1 py-1">
            <span class="min-w-0"><b class="font-semibold text-slate-900">${escapeHtml(this.person(id).name)}</b> <span class="text-[13px] text-slate-500">${when}</span></span>
            <b class="whitespace-nowrap tabular-nums text-slate-900">${hoursText(hours)}</b>
          </div>`).join("")}
        <div class="flex justify-between gap-3 border-t border-slate-200 px-1 pt-2">
          <span class="tabular-nums text-slate-500">${totals.length} ${totals.length === 1 ? "person" : "personer"}</span>
          <b class="tabular-nums text-slate-900">${hoursText(totals.reduce((sum, p) => sum + p.hours, 0))} i alt</b>
        </div>
      </div>`
  }

  // Step 2 counts everyone for the whole call-out. With swaps, the rows there show each person's own hours,
  // and the total is only shown here.
  correctStep2(totals) {
    this.form.querySelector("[data-crew-target='total']").hidden = this.rows.length > 0
    totals.forEach(({ id, hours }) => {
      const row = this.form.querySelector(`[data-crew-target='row'][data-user-id='${id}'] [data-crew-target='hours']`)
      row.textContent = hoursText(hours)
    })
  }

  // The hidden fields that are sent with the form.
  writeFields() {
    const rows = this.rows.flatMap((row, i) => [ "clock", "out_user_id", "in_user_id", "out_hours", "in_hours" ].map(key =>
      hiddenField(`incident[swaps][${i}][${key}]`, row[key])))
    const seats = this.timeline.moments.filter(m => m.clock).flatMap(m =>
      [ ...m.places ].map(([ id, place ]) => hiddenField(`incident[seats_after][${m.clock}][${id}]`, place)))
    this.fieldsTarget.replaceChildren(...rows, ...seats)
  }
}

const COLUMNS = "grid grid-cols-[3.5rem_minmax(0,1fr)_4.25rem] items-start gap-2 sm:grid-cols-[minmax(0,1fr)_5.5rem_3.75rem_minmax(0,1.2fr)_3.75rem_2rem]"
const PHONE_LABEL = "pt-2.5 text-[13px] text-slate-500 sm:hidden"
const NOTE = "pb-2 text-[13px] font-semibold text-amber-800"
// The replacement's hours when they are worked out, not typed.
const WORKED_OUT = "border-sky-200 bg-sky-50 text-sky-800"
const INPUT = "block w-full min-w-0 rounded-lg border border-slate-300 bg-white px-2 py-2 font-semibold text-slate-900 tabular-nums focus:border-red-500 focus:outline-none focus:ring-4 focus:ring-red-500/10 disabled:bg-slate-50 disabled:text-slate-500"

// Someone who just took over is known by whom they replaced, so picking another replacement keeps the seats.
function stableIds({ out, rows }) {
  return new Map(out.map(id => {
    const row = rows.find(r => r.in_user_id === id)
    return [ id, row ? `replaced-${row.out_user_id}` : id ]
  }))
}

function renameKeys(map, names) {
  return new Map([ ...map ].map(([ key, value ]) => [ names.get(key), value ]))
}

function rename(map, from, to) {
  if (from === to || !map.has(from)) return
  map.set(to, map.get(from))
  map.delete(from)
}
