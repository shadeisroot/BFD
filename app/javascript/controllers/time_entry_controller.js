import { Controller } from "@hotwired/stimulus"

// The Andre timer form (app/views/time_entries/_form.html.erb).
// Step 2: tapping a person picks them (they turn red) or takes them off again. "Vælg alle" picks a whole team,
// "Kun mig" only the team leader themself.
// Step 3: everyone picked gets a row with their hours, starting at Timer pr. person. A row changed by hand
// keeps its own hours when Timer pr. person changes.
// What is sent: only the hours of picked people (the other rows are disabled), as time_entry[people][USER_ID].
export default class extends Controller {
  static targets = [ "pill", "team", "row", "hours", "defaultHours", "pickedCount", "peopleCount", "total", "empty" ]

  connect() {
    this.refresh()
  }

  toggle(event) {
    const id = event.currentTarget.dataset.userId
    this.set(id, this.rowFor(id).hidden)
    this.refresh()
  }

  // Picks everyone on the team, or takes them all off when they are all picked already.
  pickTeam(event) {
    const pills = event.currentTarget.closest("[data-time-entry-target=team]").querySelectorAll("[data-time-entry-target=pill]")
    const ids = [ ...pills ].map((pill) => pill.dataset.userId)
    const allOn = ids.every((id) => !this.rowFor(id).hidden)
    ids.forEach((id) => this.set(id, !allOn))
    this.refresh()
  }

  // Kun mig: picks only the person on the button (the team leader themself) and takes everyone else off.
  pickOnly(event) {
    const me = event.currentTarget.dataset.userId
    this.rowTargets.forEach((row) => this.set(row.dataset.userId, row.dataset.userId === me))
    this.refresh()
  }

  changeDefault() {
    this.rowTargets.forEach((row) => {
      if (!("edited" in row.dataset)) this.inputFor(row).value = this.defaultHoursTarget.value
    })
    this.refresh()
  }

  editRow(event) {
    event.currentTarget.closest("[data-time-entry-target=row]").dataset.edited = ""
    this.refresh()
  }

  // private

  set(id, on) {
    const row = this.rowFor(id)
    if (on && row.hidden) {
      delete row.dataset.edited
      this.inputFor(row).value = this.defaultHoursTarget.value
    }
    row.hidden = !on
    this.inputFor(row).disabled = !on
    this.pillTargets.find((pill) => pill.dataset.userId === id).setAttribute("aria-pressed", on)
  }

  refresh() {
    const picked = this.rowTargets.filter((row) => !row.hidden)
    // Whole hours, rounded up like when it is saved (TimeEntryParticipant#hours=).
    const total = picked.reduce((sum, row) => sum + (Math.ceil(parseFloat(this.inputFor(row).value.replace(",", "."))) || 0), 0)
    this.pickedCountTarget.textContent = `${picked.length} valgt`
    this.peopleCountTarget.textContent = `${picked.length} ${picked.length === 1 ? "person" : "personer"}`
    this.totalTarget.textContent = `${total} ${total === 1 ? "time" : "timer"} i alt`
    this.emptyTarget.hidden = picked.length > 0
  }

  rowFor(id) {
    return this.rowTargets.find((row) => row.dataset.userId === String(id))
  }

  inputFor(row) {
    return row.querySelector("input")
  }
}
