// A vehicle's seats drawn like the truck seen from above, for steps 3 and 4 on the call-out form.
// The report draws the same in app/views/incidents/_truck.html.erb.
import { escapeHtml } from "lib/html"

const WHEEL = '<svg class="h-3 w-3" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" aria-hidden="true"><circle cx="12" cy="12" r="9"/><circle cx="12" cy="12" r="2.2"/><path stroke-linecap="round" d="M12 14.2V21M9.9 11.4 3.4 9.8M14.1 11.4l6.5-1.6"/></svg>'

const TONES = {
  driver: { box: "bg-sky-50 ring-sky-600/25", label: "text-sky-700" },
  leader: { box: "bg-red-50 ring-red-600/20", label: "text-red-700" },
  other: { box: "bg-slate-50 ring-slate-200", label: "text-slate-500" }
}

// The name of each seat, the same as IncidentParticipation.seat_label.
// occupant(seat) is the id of who sits there (or undefined), and leader the holdleder's id.
export function seatLabels(vehicle, occupant, leader) {
  const isLeader = seat => occupant(seat) !== undefined && occupant(seat) === leader
  return Array.from({ length: vehicle.seats }, (_, seat) => {
    if (seat === 0) return { text: isLeader(0) ? "Chauffør / Holdleder" : "Chauffør", kind: "driver" }
    if (seat === 1 && isLeader(1)) return { text: "Holdleder", kind: "leader" }
    return { text: `Plads ${isLeader(1) ? seat - 1 : seat}`, kind: "other" }
  })
}

// Forrest at the top, the driver and the passenger side by side, then the seats behind two by two.
// - person(id):              { name, initials, avatar }
// - attributes(place, id):   what each seat needs for its controller. A place is "vehicleId:seat".
// - selected(place, id):     whether the seat is the one tapped
// - emptyText, highlightEmpty: what an empty seat says, and whether it stands out
// - corner(id):              a button in the corner of a taken seat (optional)
export function truckSeats(vehicle, { occupant, leader, person, attributes, selected, emptyText = "Tom plads", highlightEmpty = false, corner }) {
  const seats = seatLabels(vehicle, occupant, leader).map(({ text, kind }, seat) => {
    const id = occupant(seat)
    const place = `${vehicle.id}:${seat}`
    const divider = seat === 2 ? '<div class="col-span-2 border-t border-dashed border-slate-200" aria-hidden="true"></div>' : ""
    const label = `${kind === "driver" ? WHEEL : ""}${text}`
    const outline = selected(place, id) ? "outline-2 outline-red-500" : ""
    if (id === undefined) {
      return `${divider}
        <button type="button" data-seat="${place}" ${attributes(place)}
                class="drop flex min-h-16 flex-col justify-center gap-1 rounded-xl border-[1.5px] border-dashed px-2.5 py-2 text-left cursor-pointer ${highlightEmpty ? "border-red-400 bg-white" : "border-slate-300 bg-slate-50"} ${outline}">
          <span class="inline-flex items-center gap-1 text-[11px] font-extrabold text-slate-400">${label}</span>
          <span class="text-[12.5px] text-slate-400">${emptyText}</span>
        </button>`
    }
    // A button can't have another button inside, so a seat with one in the corner is a div.
    const [ open, close ] = corner ? [ 'div role="button" tabindex="0"', "div" ] : [ 'button type="button"', "button" ]
    return `${divider}
      <${open} data-seat="${place}" data-person-id="${id}" ${attributes(place, id)}
           class="drop relative flex min-h-16 min-w-0 flex-col justify-center gap-1 rounded-xl px-2.5 py-2 text-left ring-1 ring-inset ${corner ? "cursor-grab" : "cursor-pointer"} ${TONES[kind].box} ${outline}">
        <span class="inline-flex min-w-0 items-center gap-1 text-[11px] font-extrabold leading-tight ${corner ? "pr-5" : ""} ${TONES[kind].label}">${label}</span>
        <span class="flex w-full min-w-0 items-center gap-2">${avatar(person(id), "h-7 w-7 text-[10px]")}<b class="truncate text-[13px] font-semibold text-slate-900">${escapeHtml(person(id).name)}</b></span>
        ${corner ? corner(id) : ""}
      </${close}>`
  }).join("")

  return `
    <div class="-mb-1 text-center text-[10.5px] font-bold uppercase tracking-wider text-slate-400">Forrest</div>
    <div class="grid grid-cols-2 gap-2">${seats}</div>`
}

// Someone's initials in their team's color.
export function avatar(person, size) {
  return `<span class="grid flex-none place-items-center rounded-full font-bold ${size} ${person.avatar}">${escapeHtml(person.initials)}</span>`
}

// The holdleder sits on the passenger seat unless they drove, so further back they swap with whoever sits there.
// places: Map of id -> "vehicleId:seat", changed in place.
export function moveLeaderToFront(places, leader) {
  const [ vehicle, seat ] = (places.get(leader) || "").split(":")
  if (!(Number(seat) > 1)) return

  const passenger = [ ...places ].find(([, place ]) => place === `${vehicle}:1`)
  if (passenger) places.set(passenger[0], `${vehicle}:${seat}`)
  places.set(leader, `${vehicle}:1`)
}
