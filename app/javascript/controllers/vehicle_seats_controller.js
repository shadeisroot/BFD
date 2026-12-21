import { Controller } from "@hotwired/stimulus"
import { escapeHtml, hiddenField } from "lib/html"
import { pickedCrew } from "lib/picked_crew"
import { avatar, seatLabels, truckSeats } from "lib/truck"

// Step 3 on the call-out form: where everyone sat (app/views/incidents/_vehicles.html.erb).
// - Only the vehicles that went out are shown. The others are behind the "+ Vandtender" buttons, and "Fjern" takes
//   a vehicle off again (its people go back to "Mødte selv op").
// - Each vehicle is drawn as its seats from the front: seat 0 is the driver's seat (Chauffør), seat 1 the passenger
//   seat, then the seats behind. The names are the same as IncidentParticipation.seat_label:
//   Chauffør (or "Chauffør / Holdleder" when the holdleder drove), Holdleder on the passenger seat, then 1, 2, 3 …
// - Drag a person onto a seat, or tap the person and then the seat. A taken seat swaps the two people.
//   Dropping on "Mødte selv op" takes them out of the vehicle.
// - The holdleder always sits on the passenger seat, unless they drove: put further back, they swap to the front.
// - Ej indsat didn't go out, so they can't be put in a vehicle; changing someone to Ej indsat takes them out.
//
// Who is on the call-out comes from steps 1 and 2 (crew_controller.js): this reads the picked rows and their roles
// from the form whenever something on the form changes, so the two always agree.
// What is sent: incident[vehicles][USER_ID] = vehicle id, and incident[seats][USER_ID] = seat.
export default class extends Controller {
  static targets = [ "cards", "add", "unplaced", "fields", "line", "warning" ]
  static values = { people: Object, vehicles: Array, seats: Object }

  connect() {
    // user id -> { vehicle: id, seat: 0, 1, 2 … }
    this.seats = new Map(Object.entries(this.seatsValue).map(([ id, s ]) => [ Number(id), { vehicle: s.vehicle, seat: s.seat } ]))
    // The vehicles shown: the ones someone sits in, plus the ones added with the buttons.
    this.shown = new Set([ ...this.seats.values() ].map(s => s.vehicle))
    this.picked = null // a person tapped, waiting for a seat
    this.form = this.element.closest("form")
    this.redraw = () => requestAnimationFrame(() => this.render())
    this.form.addEventListener("change", this.redraw)
    this.form.addEventListener("click", this.redraw)
    this.startDrag = this.pointerDown.bind(this)
    this.element.addEventListener("pointerdown", this.startDrag)
    this.render()
  }

  disconnect() {
    this.form.removeEventListener("change", this.redraw)
    this.form.removeEventListener("click", this.redraw)
    this.element.removeEventListener("pointerdown", this.startDrag)
    this.endDrag()
  }

  // Actions (from the buttons drawn below)

  addVehicle(event) {
    this.shown.add(Number(event.currentTarget.dataset.vehicleId))
    this.render()
  }

  removeVehicle(event) {
    const vehicleId = Number(event.currentTarget.dataset.vehicleId)
    for (const [ id, s ] of [ ...this.seats ]) if (s.vehicle === vehicleId) this.seats.delete(id)
    this.shown.delete(vehicleId)
    this.picked = null
    this.render()
  }

  takeOut(event) {
    this.seats.delete(Number(event.currentTarget.dataset.personId))
    this.picked = null
    this.render()
  }

  // A tap on a person (picks them) or on a seat (puts the picked person there).
  tap(event) {
    if (this.justDragged) return
    const seat = event.currentTarget.dataset.seat
    const person = Number(event.currentTarget.dataset.personId) || null
    if (this.picked && seat !== undefined) {
      if (person === this.picked) this.picked = null
      else this.place(this.picked, seat)
    } else if (this.picked && seat === undefined && !person) {
      this.seats.delete(this.picked) // tapped "Mødte selv op"
      this.picked = null
    } else {
      this.picked = person && person !== this.picked ? person : null
    }
    this.render()
  }

  // Private

  // Puts someone on a seat ("vehicleId:seat"). Whoever sat there takes their old place, or goes to "Mødte selv op".
  place(id, where) {
    const [ vehicle, seat ] = where.split(":").map(Number)
    const from = this.seats.get(id)
    const other = this.occupant(vehicle, seat)
    if (other !== undefined && other !== id) {
      if (from) this.seats.set(other, { ...from })
      else this.seats.delete(other)
    }
    this.seats.set(id, { vehicle, seat })
    this.picked = null
  }

  occupant(vehicle, seat) {
    for (const [ id, s ] of this.seats) if (s.vehicle === vehicle && s.seat === seat) return id
  }

  person(id) {
    return this.peopleValue[String(id)] || { name: "?", initials: "?", avatar: "" }
  }

  byName(ids) {
    return ids.sort((a, b) => this.person(a).name.localeCompare(this.person(b).name, "da"))
  }

  labels(vehicle) {
    return seatLabels(vehicle, seat => this.occupant(vehicle.id, seat), this.leader)
  }

  render() {
    const crew = pickedCrew(this.form)
    this.leader = crew.find(p => p.role === "leader")?.id
    const goingOut = crew.filter(p => p.role !== "not_deployed").map(p => p.id)
    const notOut = this.byName(crew.filter(p => p.role === "not_deployed").map(p => p.id))
    // Anyone no longer on the call-out, or now Ej indsat, leaves their vehicle.
    for (const id of [ ...this.seats.keys() ]) if (!goingOut.includes(id)) this.seats.delete(id)
    if (this.picked && !goingOut.includes(this.picked)) this.picked = null

    // The holdleder sits on the passenger seat unless they drove: swap them to the front.
    const leaderSeat = this.seats.get(this.leader)
    if (leaderSeat && leaderSeat.seat > 1) {
      const front = this.occupant(leaderSeat.vehicle, 1)
      if (front !== undefined) this.seats.set(front, { vehicle: leaderSeat.vehicle, seat: leaderSeat.seat })
      this.seats.set(this.leader, { vehicle: leaderSeat.vehicle, seat: 1 })
    }

    const shown = this.vehiclesValue.filter(vehicle => this.shown.has(vehicle.id))
    const addable = this.vehiclesValue.filter(vehicle => !this.shown.has(vehicle.id) && !vehicle.workshop)
    const unplaced = this.byName(goingOut.filter(id => !this.seats.has(id)))

    this.cardsTarget.innerHTML = shown.map(vehicle => this.card(vehicle)).join("")
    this.addTarget.innerHTML = addable.length ? `
      <span class="text-[13px] font-bold text-slate-700">Tilføj køretøj:</span>
      ${addable.map(vehicle => `
        <button type="button" data-vehicle-id="${vehicle.id}" data-action="vehicle-seats#addVehicle"
                class="inline-flex items-center gap-1.5 rounded-full border-[1.5px] border-dashed border-slate-300 bg-white py-1.5 pl-2.5 pr-3.5 text-[13px] font-bold text-slate-900 hover:border-red-500 hover:text-red-700 cursor-pointer">
          + ${escapeHtml(vehicle.name)} <small class="font-semibold text-slate-500">${vehicle.seats} pladser</small>
        </button>`).join("")}` : ""
    this.unplacedTarget.innerHTML = this.unplacedBox(unplaced, notOut)
    this.writeFields()

    const out = shown.filter(vehicle => this.inside(vehicle).length)
    this.lineTarget.innerHTML = out.length
      ? out.map(vehicle => {
          const labels = this.labels(vehicle)
          const names = this.inside(vehicle).map(id => {
            const label = labels[this.seats.get(id).seat]
            return `${escapeHtml(this.person(id).name.split(" ")[0])} (${label.text.toLowerCase()})`
          })
          return `<b class="font-semibold text-slate-800">${escapeHtml(vehicle.name)}</b>: ${names.join(", ")}`
        }).join(" · ")
      : "Ingen køretøjer kørt ud"

    const warnings = out.filter(vehicle => this.occupant(vehicle.id, 0) === undefined)
                        .map(vehicle => `Ingen sidder på chaufførpladsen i ${escapeHtml(vehicle.name)}.`)
    this.warningTarget.innerHTML = warnings.join("<br>")
    this.warningTarget.hidden = warnings.length === 0
  }

  // The people in a vehicle, from the front.
  inside(vehicle) {
    return [ ...this.seats ].filter(([, s]) => s.vehicle === vehicle.id).sort(([, a], [, b]) => a.seat - b.seat).map(([ id ]) => id)
  }

  card(vehicle) {
    const used = this.inside(vehicle).length
    const seats = truckSeats(vehicle, {
      occupant: seat => this.occupant(vehicle.id, seat),
      leader: this.leader,
      person: id => this.person(id),
      attributes: (place, id) => id === undefined
        ? `${vehicle.workshop ? "disabled" : `data-drop="${place}"`} data-action="vehicle-seats#tap"`
        : `${vehicle.workshop ? "" : `data-drop="${place}"`} data-action="click->vehicle-seats#tap"`,
      selected: (place, id) => id !== undefined && id === this.picked,
      emptyText: this.picked ? `Sæt ${escapeHtml(this.person(this.picked).name.split(" ")[0])} her` : "Tom plads",
      highlightEmpty: Boolean(this.picked),
      corner: id => `
        <button type="button" data-person-id="${id}" data-action="vehicle-seats#takeOut:stop" aria-label="Tag ${escapeHtml(this.person(id).name)} ud af ${escapeHtml(vehicle.name)}"
                class="absolute right-1 top-1 grid h-6 w-6 place-items-center rounded-full text-slate-400 hover:bg-white hover:text-red-600 cursor-pointer">×</button>`
    })

    return `
      <div class="flex min-w-0 flex-col gap-3 rounded-2xl bg-white p-4 ring-1 ${used ? "ring-slate-300" : "ring-slate-200"}">
        <div class="flex items-start justify-between gap-2">
          <div class="flex items-center gap-2.5">
            <span class="grid h-10 w-10 place-items-center rounded-xl bg-slate-100 text-slate-700">${TRUCK}</span>
            <div><b class="block font-extrabold text-slate-900">${escapeHtml(vehicle.name)}</b><small class="text-xs text-slate-500">${escapeHtml(vehicle.callsign || "")}${vehicle.workshop ? " · på værksted" : ""}</small></div>
          </div>
          <div class="flex flex-col items-end gap-0.5">
            <span class="text-xs tabular-nums text-slate-500">${used}/${vehicle.seats} pladser</span>
            <button type="button" data-vehicle-id="${vehicle.id}" data-action="vehicle-seats#removeVehicle" aria-label="Fjern ${escapeHtml(vehicle.name)} fra udrykningen"
                    class="rounded-full px-2 py-0.5 text-xs font-bold text-slate-400 hover:bg-slate-50 hover:text-red-600 cursor-pointer">Fjern</button>
          </div>
        </div>
        ${seats}
      </div>`
  }

  unplacedBox(unplaced, notOut) {
    const chip = id => `
      <span data-person-id="${id}" data-action="click->vehicle-seats#tap:stop" role="button" tabindex="0"
            class="inline-flex cursor-grab items-center gap-1.5 rounded-full py-1 pl-1 pr-3 font-semibold text-slate-800 ring-1 ring-inset ${this.picked === id ? "bg-red-50 ring-2 ring-red-500" : "bg-white ring-slate-200"}">
        ${avatar(this.person(id), "h-6 w-6 text-[9px]")}${escapeHtml(this.person(id).name)}${id === this.leader ? ' <span class="text-[11px] font-extrabold text-red-700">Holdleder</span>' : ""}
      </span>`
    return `
      <div data-drop="" data-action="click->vehicle-seats#tap" class="drop flex flex-col gap-2 rounded-2xl bg-slate-50 p-4 ring-1 ring-inset ring-slate-200">
        <b class="text-[13px] font-bold text-slate-700">Mødte selv op / ikke i et køretøj <span class="font-semibold text-slate-400">· ${unplaced.length}</span></b>
        <div class="flex min-h-[2.25rem] flex-wrap gap-1.5">
          ${unplaced.map(chip).join("") || '<span class="text-[13px] text-slate-400">Alle indsatte sidder i et køretøj. Slip en her for at tage vedkommende ud.</span>'}
        </div>
      </div>
      ${notOut.length ? `<p class="mt-2 px-1 text-[13px] text-slate-500">Ej indsat (kørte ikke ud): ${notOut.map(id => `<b class="font-semibold text-slate-700">${escapeHtml(this.person(id).name)}</b>`).join(", ")}</p>` : ""}`
  }

  // The hidden fields that are sent with the form.
  writeFields() {
    this.fieldsTarget.replaceChildren(...[ ...this.seats ].flatMap(([ id, s ]) => [
      hiddenField(`incident[vehicles][${id}]`, s.vehicle),
      hiddenField(`incident[seats][${id}]`, s.seat)
    ]))
    // Step 4 (swaps_controller.js) starts from these seats.
    this.fieldsTarget.dataset.ready = "true"
    this.dispatch("changed")
  }

  // Drag and drop with pointer events (mouse, finger and pen alike).
  // A drag starts after the pointer has moved a few pixels, so a tap is still a tap.
  pointerDown(event) {
    const item = event.target.closest("[data-person-id]:not(button)")
    if (!item || event.target.closest("button") || event.button > 0) return
    this.drag = { item, id: Number(item.dataset.personId), x0: event.clientX, y0: event.clientY, ghost: null }
    this.moveDrag = this.pointerMove.bind(this)
    this.dropDrag = this.pointerUp.bind(this)
    this.cancelDrag = () => this.endDrag()
    window.addEventListener("pointermove", this.moveDrag, { passive: false })
    window.addEventListener("pointerup", this.dropDrag)
    window.addEventListener("pointercancel", this.cancelDrag)
  }

  pointerMove(event) {
    const drag = this.drag
    if (!drag) return
    if (!drag.ghost) {
      if (Math.hypot(event.clientX - drag.x0, event.clientY - drag.y0) < 6) return // not a drag yet
      const box = drag.item.getBoundingClientRect()
      drag.dx = drag.x0 - box.left
      drag.dy = drag.y0 - box.top
      drag.ghost = drag.item.cloneNode(true)
      drag.ghost.classList.add("drag-ghost")
      drag.ghost.style.width = `${box.width}px`
      document.body.append(drag.ghost)
      drag.item.classList.add("drag-source")
      this.dropAreas().forEach(area => area.classList.add("drop-ready"))
    }
    event.preventDefault()
    drag.ghost.style.left = `${event.clientX - drag.dx}px`
    drag.ghost.style.top = `${event.clientY - drag.dy}px`
    const over = this.dropAreaAt(event.clientX, event.clientY)
    this.dropAreas().forEach(area => area.classList.toggle("drop-over", area === over))
  }

  pointerUp(event) {
    const drag = this.drag
    const target = drag?.ghost ? this.dropAreaAt(event.clientX, event.clientY) : null
    // The click that follows a drag must not count as a tap.
    if (drag?.ghost) { this.justDragged = true; setTimeout(() => { this.justDragged = false }, 0) }
    this.endDrag()
    if (!target) return
    if (target.dataset.drop) this.place(drag.id, target.dataset.drop)
    else this.seats.delete(drag.id)
    this.picked = null
    this.render()
  }

  endDrag() {
    if (!this.drag) return
    this.drag.ghost?.remove()
    this.drag.item.classList.remove("drag-source")
    this.dropAreas().forEach(area => area.classList.remove("drop-ready", "drop-over"))
    window.removeEventListener("pointermove", this.moveDrag)
    window.removeEventListener("pointerup", this.dropDrag)
    window.removeEventListener("pointercancel", this.cancelDrag)
    this.drag = null
  }

  dropAreas() {
    return [ ...this.element.querySelectorAll("[data-drop]") ]
  }

  dropAreaAt(x, y) {
    const area = document.elementFromPoint(x, y)?.closest("[data-drop]")
    return area && this.element.contains(area) ? area : null
  }
}

const TRUCK = '<svg class="h-5 w-5" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" aria-hidden="true"><path stroke-linecap="round" stroke-linejoin="round" d="M8.25 18.75a1.5 1.5 0 0 1-3 0m3 0a1.5 1.5 0 0 0-3 0m3 0h6m-9 0H3.38a1.13 1.13 0 0 1-1.13-1.13V14.25m17.25 4.5a1.5 1.5 0 0 1-3 0m3 0a1.5 1.5 0 0 0-3 0m3 0h1.13c.62 0 1.13-.5 1.1-1.12a17.9 17.9 0 0 0-3.21-9.68 2.06 2.06 0 0 0-1.6-.95H14.25M16.5 18.75h-2.25m0-11.18v-.96c0-.57-.42-1.05-.98-1.11a48.6 48.6 0 0 0-10.04 0 1.12 1.12 0 0 0-.98 1.11v7.64m12-6.68v6.68m0 0H2.25"/></svg>'
