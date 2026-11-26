import { Controller } from "@hotwired/stimulus"

// The crew picker on the call-out form (app/views/incidents/_crew.html.erb).
// Step 1: tapping a person picks them (they turn red) or takes them off again.
// Step 2: everyone picked gets a row with a dropdown: Indsat, Chauffør or Ej indsat.
// The team leader is always on, can't be removed, and has no dropdown. In rare cases the leader also drove:
// then "Også chauffør" is ticked on the leader's row, and the leader counts as a driver too (hours don't change).
// Hours follow along: everyone gets the compensation, except Ej indsat who always gets 2.
//
// What is sent to the server: only the dropdowns of picked people (the others are disabled),
// as incident[crew][USER_ID] = role, plus the admin's leader dropdown and the leader's "Også chauffør".
export default class extends Controller {
  static targets = [ "pill", "team", "teamCount", "pickedCount", "row", "role", "fixedRole", "hours",
                     "empty", "summary", "total", "compensation", "leaderSelect", "alsoDriver" ]
  static values = { leader: Number, notDeployedHours: { type: Number, default: 2 } }

  connect() {
    this.refresh()
  }

  // Step 1: pick or un-pick someone. The team leader can't be un-picked.
  toggle(event) {
    const id = Number(event.currentTarget.dataset.userId)
    if (id === this.leaderValue) return

    const row = this.rowFor(id)
    if (row.hidden) {
      this.showRow(row, "deployed")
    } else {
      this.hideRow(row)
    }
    this.refresh()
  }

  // Admin only: pick who was team leader. The old leader stays on the call-out as Indsat.
  // "Også chauffør" starts unticked for the new leader.
  changeLeader() {
    const old = this.leaderValue
    this.alsoDriverTargets.forEach(box => { box.checked = false })
    this.leaderValue = Number(this.leaderSelectTarget.value) || 0
    if (old) this.showRow(this.rowFor(old), "deployed")
    if (this.leaderValue) this.rowFor(this.leaderValue).hidden = false
    this.refresh()
  }

  // Draws everything from what is picked: pills, counts, rows, hours and totals.
  refresh() {
    const compensation = Math.max(0, parseInt(this.compensationTarget.value || "0", 10) || 0)
    const counts = { leader: 0, deployed: 0, driver: 0, not_deployed: 0 }
    let total = 0
    let picked = 0

    this.rowTargets.forEach(row => {
      const id = Number(row.dataset.userId)
      const isLeader = id === this.leaderValue
      const select = row.querySelector("select")
      const fixed = row.querySelector("[data-crew-target='fixedRole']")
      const alsoDriver = row.querySelector("[data-crew-target='alsoDriver']")

      if (isLeader) row.hidden = false
      // The leader's row has a fixed "Holdleder" label instead of a dropdown, and comes first.
      fixed.hidden = !isLeader
      alsoDriver.disabled = !isLeader // only the leader's box is sent
      select.hidden = isLeader || row.hidden
      select.disabled = isLeader || row.hidden
      row.style.order = isLeader ? -1 : 0

      const pill = this.pillTargets.find(p => Number(p.dataset.userId) === id)
      pill.setAttribute("aria-pressed", !row.hidden)
      pill.toggleAttribute("data-leader", isLeader)
      pill.title = isLeader ? "Holdlederen er altid med" : ""

      if (row.hidden) return

      const role = isLeader ? "leader" : select.value
      const hours = role === "not_deployed" ? this.notDeployedHoursValue : compensation
      row.querySelector("[data-crew-target='hours']").textContent = this.hoursText(hours)
      counts[role] += 1
      if (isLeader && alsoDriver.checked) counts.driver += 1
      total += hours
      picked += 1
    })

    this.teamTargets.forEach((team, i) => {
      const n = team.querySelectorAll("[aria-pressed='true']").length
      this.teamCountTargets[i].textContent = n ? `${n} valgt` : ""
    })

    this.pickedCountTarget.textContent = `${picked} valgt`
    this.emptyTarget.hidden = picked > 0
    this.summaryTarget.textContent = [
      counts.leader ? "1 holdleder" : "Ingen holdleder",
      `${counts.deployed} indsat`,
      `${counts.driver} chauffør`,
      `${counts.not_deployed} ej indsat`
    ].join(" · ")
    this.totalTarget.textContent = `${this.hoursText(total)} i alt`
  }

  // Private

  rowFor(id) {
    return this.rowTargets.find(row => Number(row.dataset.userId) === id)
  }

  showRow(row, role) {
    row.hidden = false
    row.querySelector("select").value = role
  }

  hideRow(row) {
    row.hidden = true
  }

  hoursText(n) {
    return `${n} ${n === 1 ? "time" : "timer"}`
  }
}
