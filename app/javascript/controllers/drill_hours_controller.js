import { Controller } from "@hotwired/stimulus"

// The Timer field on the drill form: filled in from Start and Slut, rounded up to whole hours (19:00–21:30 gives 3),
// until you type your own number. Empty it to have it filled in again. The server does the same when it is empty (Drill).
export default class extends Controller {
  static targets = ["start", "end", "hours"]

  connect() {
    // A drill whose hours are its length keeps following the time; hand-typed hours stay.
    this.auto = this.hoursTarget.value === "" || Number(this.hoursTarget.value) === this.length()
  }

  typed() {
    this.auto = this.hoursTarget.value === ""
  }

  fill() {
    const hours = this.length()
    if (this.auto && hours) this.hoursTarget.value = hours
  }

  // Whole hours from Start to Slut, or null when one of them is missing or Slut is not after Start.
  length() {
    const [hour, minute] = this.endTarget.value.split(":").map(Number)
    const start = new Date(this.startTarget.value)
    if (isNaN(start) || isNaN(hour)) return null

    const end = new Date(start)
    end.setHours(hour, minute)
    const hours = Math.ceil((end - start) / 3_600_000)
    return hours >= 1 ? Math.min(hours, 24) : null
  }
}
