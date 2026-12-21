// Who was there from when to when on a call-out with swaps, with how many hours, and who sat where after each swap.
// The same walk as app/models/crew_timeline.rb, which decides what is saved. This one shows it while the form is filled in,
// so it also accepts lines that aren't finished: a time not typed yet ("") comes last.
//
// - crew:      from the start, [{ id, role, hours, place }]. A place is "vehicleId:seat".
// - rows:      the lines, [{ clock, out_user_id, in_user_id, out_hours, in_hours }]
// - startedAt: "22:30", so 23:45 comes before 02:30 on a night call-out
// - people:    everyone who can take over, { id: { name, leads } }
// - seatsAfter(moment): the places picked by hand after a swap (Map of id -> place), or nothing for the usual ones
//
// Lines that no longer fit (the person was taken off in step 1) are left out of rows. The rest get what the form needs:
// role, locked (their hours are decided elsewhere) and choices (who could take over).
export class CrewTimeline {
  constructor({ crew, rows, startedAt, people, seatsAfter }) {
    this.startedAt = minutes(startedAt)
    this.people = Object.entries(people).map(([ id, person ]) => ({ ...person, id: Number(id) }))
                        .sort((a, b) => a.name.localeCompare(b.name, "da"))
    this.seatsAfter = seatsAfter
    this.stints = crew.map(({ id, role, hours }) => ({ id, role, hours, from: null, to: null }))
    this.places = new Map(crew.filter(p => p.place).map(p => [ p.id, p.place ]))
    this.rows = []
    this.moments = []

    const clocks = [ ...new Set(rows.map(row => row.clock)) ].sort((a, b) => this.minutesIn(a) - this.minutesIn(b))
    clocks.forEach(clock => this.relieve(clock, rows.filter(row => row.clock === clock)))
  }

  // The stints of those still there: at the end, or so far while going through the swaps.
  get onSite() {
    return this.stints.filter(stint => stint.to === null)
  }

  // Each person's hours added together, and when they were there: [{ id, hours, when }]
  totals() {
    return [ ...new Set(this.stints.map(stint => stint.id)) ].map(id => {
      const stints = this.stints.filter(stint => stint.id === id)
      return { id, hours: stints.reduce((sum, stint) => sum + wholeHours(stint.hours), 0), when: stints.map(when).join(" og ") }
    })
  }

  // Private

  minutesIn(clock) {
    return clock ? (minutes(clock) - this.startedAt + 24 * 60) % (24 * 60) : Infinity
  }

  // Everybody who leaves at this time leaves first, and then their replacements come.
  relieve(clock, rows) {
    const before = this.onSite.map(stint => stint.id)
    const freed = new Map()
    rows = rows.filter(row => this.leave(clock, row, freed))
    if (!rows.length) return

    rows.forEach(row => {
      const taken = [ ...before, ...rows.filter(other => other !== row).map(other => other.in_user_id) ]
      row.choices = this.people.filter(p => !taken.includes(p.id) && (row.role !== "leader" || p.leads))
      if (!row.choices.some(p => p.id === row.in_user_id)) row.in_user_id = null
    })
    rows.filter(row => row.in_user_id).forEach(row => {
      this.stints.push({ id: row.in_user_id, role: row.role === "leader" ? "leader" : "deployed", hours: row.in_hours, from: clock, to: null })
      if (freed.has(row)) this.places.set(row.in_user_id, freed.get(row))
    })
    this.rows.push(...rows)

    const moment = { clock, rows, places: new Map(this.places), leader: this.onSite.find(s => s.role === "leader")?.id,
                     out: this.onSite.filter(s => s.role !== "not_deployed").map(s => s.id) }
    moment.places = this.seatsAfter(moment) || moment.places
    this.places = new Map(moment.places)
    this.moments.push(moment)
  }

  leave(clock, row, freed) {
    const stint = this.onSite.find(s => s.id === row.out_user_id)
    if (!stint) return false

    // Whoever came as a replacement already has their hours from that line, and Ej indsat keeps their 2 hours.
    row.locked = stint.role === "not_deployed" || stint.from !== null
    if (row.locked) row.out_hours = stint.hours
    else stint.hours = row.out_hours
    stint.to = clock
    row.role = stint.role
    if (this.places.has(stint.id)) freed.set(row, this.places.get(stint.id))
    this.places.delete(stint.id)
    return true
  }
}

function minutes(clock) {
  const [ hour, minute ] = (clock || "00:00").split(":").map(Number)
  return hour * 60 + minute
}

function wholeHours(value) {
  return Math.max(0, parseInt(value, 10) || 0)
}

// "hele udrykningen", "til kl. 02:30", … the same as IncidentsHelper#stints_label. A time not typed yet is "?".
function when({ from, to }) {
  if (from !== null && to !== null) return `kl. ${from || "?"}–${to || "?"}`
  if (from !== null) return `fra kl. ${from || "?"}`
  return to === null ? "hele udrykningen" : `til kl. ${to || "?"}`
}
