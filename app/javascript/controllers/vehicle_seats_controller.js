import { Controller } from "@hotwired/stimulus"

// Step 3 on the call-out form: who was in which vehicle, and who drove it (app/views/incidents/_vehicles.html.erb).
// - A card per vehicle. Drag a person onto a card (anywhere on it) to put them in that vehicle, onto another card
//   to move them, or onto "Mødte selv op" to take them out. The "+ Sæt en person i …" list does the same without dragging.
// - The steering wheel ("Kørte?") marks who drove. One driver per vehicle: marking someone takes it from the other.
// - Ej indsat didn't go out, so they can't be put in a vehicle; changing someone to Ej indsat takes them out.
//
// Who is on the call-out comes from steps 1 and 2 (crew_controller.js): this reads the picked rows and their roles
// from the form whenever something on the form changes, so the two always agree.
// What is sent: incident[vehicles][USER_ID] = vehicle id, and incident[drivers][] = USER_ID for each driver.
export default class extends Controller {
  static targets = [ "cards", "unplaced", "fields", "line", "warning" ]
  static values = { people: Object, vehicles: Array, seats: Object }

  connect() {
    // user id -> { vehicle: id, drove: true/false }
    this.seats = new Map(Object.entries(this.seatsValue).map(([id, seat]) => [ Number(id), { vehicle: seat.vehicle, drove: seat.drove } ]))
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

  // Actions (from the buttons and lists drawn below)

  toggleDriver(event) {
    const id = Number(event.currentTarget.dataset.personId)
    const seat = this.seats.get(id)
    if (!seat) return
    const wasDriver = seat.drove
    this.seats.forEach(other => { if (other.vehicle === seat.vehicle) other.drove = false })
    seat.drove = !wasDriver
    this.render()
  }

  takeOut(event) {
    this.seats.delete(Number(event.currentTarget.dataset.personId))
    this.render()
  }

  putIn(event) {
    const id = Number(event.currentTarget.value)
    if (id) this.seat(id, Number(event.currentTarget.dataset.vehicleId))
  }

  // Private

  // Puts someone in a vehicle (or takes them out with null). Moving to another vehicle means they no longer drive.
  seat(id, vehicleId) {
    const seat = this.seats.get(id)
    if (!vehicleId) this.seats.delete(id)
    else if (!seat || seat.vehicle !== vehicleId) this.seats.set(id, { vehicle: vehicleId, drove: false })
    this.render()
  }

  // Who is on the call-out, from steps 1 and 2: the visible rows, and each one's role.
  crew() {
    return [ ...this.form.querySelectorAll("[data-crew-target='row']:not([hidden])") ].map(row => {
      const fixed = row.querySelector("[data-crew-target='fixedRole']")
      return { id: Number(row.dataset.userId), role: fixed && !fixed.hidden ? "leader" : row.querySelector("select").value }
    })
  }

  person(id) {
    return this.peopleValue[String(id)] || { name: "?", initials: "?", avatar: "" }
  }

  byName(ids) {
    return ids.sort((a, b) => this.person(a).name.localeCompare(this.person(b).name, "da"))
  }

  render() {
    const crew = this.crew()
    const goingOut = crew.filter(p => p.role !== "not_deployed").map(p => p.id)
    const notOut = this.byName(crew.filter(p => p.role === "not_deployed").map(p => p.id))
    // Anyone no longer on the call-out, or now Ej indsat, leaves their vehicle.
    for (const id of [ ...this.seats.keys() ]) if (!goingOut.includes(id)) this.seats.delete(id)

    const inVehicle = vehicleId => this.byName([ ...this.seats ].filter(([, seat]) => seat.vehicle === vehicleId).map(([ id ]) => id))
    const unplaced = this.byName(goingOut.filter(id => !this.seats.has(id)))

    this.cardsTarget.innerHTML = this.vehiclesValue.map(vehicle => this.card(vehicle, inVehicle(vehicle.id), unplaced)).join("")
    this.unplacedTarget.innerHTML = this.unplacedBox(unplaced, notOut)
    this.writeFields()

    const out = this.vehiclesValue.filter(vehicle => inVehicle(vehicle.id).length)
    this.lineTarget.innerHTML = out.length
      ? out.map(vehicle => `<b class="font-semibold text-slate-800">${escapeHtml(vehicle.name)}</b>: ${inVehicle(vehicle.id).map(id => escapeHtml(this.person(id).name.split(" ")[0]) + (this.seats.get(id).drove ? " (kørte)" : "")).join(", ")}`).join(" · ")
      : "Ingen køretøjer kørt ud"

    const warnings = [
      ...out.filter(vehicle => !inVehicle(vehicle.id).some(id => this.seats.get(id).drove)).map(vehicle => `Ingen er markeret som chauffør i ${escapeHtml(vehicle.name)}.`),
      ...out.filter(vehicle => inVehicle(vehicle.id).length > vehicle.seats).map(vehicle => `${escapeHtml(vehicle.name)} har kun ${vehicle.seats} pladser.`)
    ]
    this.warningTarget.innerHTML = warnings.join("<br>")
    this.warningTarget.hidden = warnings.length === 0
  }

  card(vehicle, inside, unplaced) {
    const avatar = id => `<span class="grid h-7 w-7 flex-none place-items-center rounded-full text-[10px] font-bold ${this.person(id).avatar}">${escapeHtml(this.person(id).initials)}</span>`
    const rows = inside.map(id => {
      const drove = this.seats.get(id).drove
      return `
        <div data-person-id="${id}" class="grid cursor-grab grid-cols-[1.75rem_minmax(0,1fr)_auto_auto] items-center gap-2 rounded-xl px-2 py-1.5 ${drove ? "bg-sky-50 ring-1 ring-inset ring-sky-600/20" : "bg-slate-50"}">
          ${avatar(id)}
          <span class="min-w-0"><b class="block truncate font-semibold text-slate-900">${escapeHtml(this.person(id).name)}</b>${drove ? '<small class="text-xs font-bold text-sky-700">Chauffør</small>' : ""}</span>
          <button type="button" data-person-id="${id}" data-action="vehicle-seats#toggleDriver" aria-pressed="${drove}"
                  class="inline-flex items-center gap-1 rounded-full px-2 py-1 text-[12px] font-bold cursor-pointer ${drove ? "bg-sky-600 text-white" : "text-slate-500 hover:bg-white hover:text-slate-900"}">${WHEEL}${drove ? "Kørte" : "Kørte?"}</button>
          <button type="button" data-person-id="${id}" data-action="vehicle-seats#takeOut" aria-label="Tag ${escapeHtml(this.person(id).name)} ud af ${escapeHtml(vehicle.name)}"
                  class="grid h-7 w-7 place-items-center rounded-full text-slate-400 hover:bg-white hover:text-red-600 cursor-pointer">×</button>
        </div>`
    }).join("")

    return `
      <div ${vehicle.workshop ? "" : `data-drop="${vehicle.id}"`} class="drop flex flex-col gap-3 rounded-2xl bg-white p-4 ring-1 ${inside.length ? "ring-slate-300" : "ring-slate-200"}">
        <div class="flex items-start justify-between gap-2">
          <div class="flex items-center gap-2.5">
            <span class="grid h-10 w-10 place-items-center rounded-xl bg-slate-100 text-slate-700">${TRUCK}</span>
            <div><b class="block font-extrabold text-slate-900">${escapeHtml(vehicle.name)}</b><small class="text-xs text-slate-500">${escapeHtml(vehicle.callsign || "")}${vehicle.workshop ? " · på værksted" : ""}</small></div>
          </div>
          <span class="text-xs tabular-nums text-slate-500">${inside.length}/${vehicle.seats} pladser</span>
        </div>
        <div class="flex min-h-[3.25rem] flex-col gap-1.5">
          ${rows || `<p class="rounded-xl border border-dashed border-slate-300 px-3 py-3.5 text-center text-[13px] text-slate-400">${vehicle.workshop ? "På værksted" : "Slip folk på køretøjet"}</p>`}
        </div>
        ${!vehicle.workshop && unplaced.length ? `
          <select data-vehicle-id="${vehicle.id}" data-action="change->vehicle-seats#putIn" aria-label="Sæt en person i ${escapeHtml(vehicle.name)}"
                  class="rounded-lg border border-slate-300 bg-white px-2.5 py-2 text-[13px] font-semibold text-slate-700">
            <option value="">+ Sæt en person i ${escapeHtml(vehicle.name)} …</option>
            ${unplaced.map(id => `<option value="${id}">${escapeHtml(this.person(id).name)}</option>`).join("")}
          </select>` : ""}
      </div>`
  }

  unplacedBox(unplaced, notOut) {
    const chip = id => `
      <span data-person-id="${id}" class="inline-flex cursor-grab items-center gap-1.5 rounded-full bg-white py-1 pl-1 pr-3 font-semibold text-slate-800 ring-1 ring-inset ring-slate-200">
        <span class="grid h-6 w-6 place-items-center rounded-full text-[9px] font-bold ${this.person(id).avatar}">${escapeHtml(this.person(id).initials)}</span>${escapeHtml(this.person(id).name)}
      </span>`
    return `
      <div data-drop="" class="drop flex flex-col gap-2 rounded-2xl bg-slate-50 p-4 ring-1 ring-inset ring-slate-200">
        <b class="text-[13px] font-bold text-slate-700">Mødte selv op / ikke i et køretøj <span class="font-semibold text-slate-400">· ${unplaced.length}</span></b>
        <div class="flex min-h-[2.25rem] flex-wrap gap-1.5">
          ${unplaced.map(chip).join("") || '<span class="text-[13px] text-slate-400">Alle indsatte sad i et køretøj. Slip en her for at tage vedkommende ud.</span>'}
        </div>
      </div>
      ${notOut.length ? `<p class="mt-2 px-1 text-[13px] text-slate-500">Ej indsat (kørte ikke ud): ${notOut.map(id => `<b class="font-semibold text-slate-700">${escapeHtml(this.person(id).name)}</b>`).join(", ")}</p>` : ""}`
  }

  // The hidden fields that are sent with the form.
  writeFields() {
    this.fieldsTarget.replaceChildren(...[ ...this.seats ].flatMap(([ id, seat ]) => {
      const fields = [ hidden(`incident[vehicles][${id}]`, seat.vehicle) ]
      if (seat.drove) fields.push(hidden("incident[drivers][]", id))
      return fields
    }))
  }

  // Drag and drop with pointer events (mouse, finger and pen alike).
  // A drag starts after the pointer has moved a few pixels, so the row's buttons still work as buttons.
  pointerDown(event) {
    const item = event.target.closest("[data-person-id]:not(button)")
    if (!item || event.target.closest("button, select") || event.button > 0) return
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
    this.endDrag()
    if (target) this.seat(drag.id, target.dataset.drop ? Number(target.dataset.drop) : null)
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

function hidden(name, value) {
  const input = document.createElement("input")
  input.type = "hidden"
  input.name = name
  input.value = value
  return input
}

function escapeHtml(text) {
  return String(text ?? "").replace(/[&<>"']/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" })[c])
}

const TRUCK = '<svg class="h-5 w-5" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" aria-hidden="true"><path stroke-linecap="round" stroke-linejoin="round" d="M8.25 18.75a1.5 1.5 0 0 1-3 0m3 0a1.5 1.5 0 0 0-3 0m3 0h6m-9 0H3.38a1.13 1.13 0 0 1-1.13-1.13V14.25m17.25 4.5a1.5 1.5 0 0 1-3 0m3 0a1.5 1.5 0 0 0-3 0m3 0h1.13c.62 0 1.13-.5 1.1-1.12a17.9 17.9 0 0 0-3.21-9.68 2.06 2.06 0 0 0-1.6-.95H14.25M16.5 18.75h-2.25m0-11.18v-.96c0-.57-.42-1.05-.98-1.11a48.6 48.6 0 0 0-10.04 0 1.12 1.12 0 0 0-.98 1.11v7.64m12-6.68v6.68m0 0H2.25"/></svg>'
const WHEEL = '<svg class="h-4 w-4" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" aria-hidden="true"><circle cx="12" cy="12" r="9"/><circle cx="12" cy="12" r="2.2"/><path stroke-linecap="round" d="M12 14.2V21M9.9 11.4 3.4 9.8M14.1 11.4l6.5-1.6"/></svg>'
