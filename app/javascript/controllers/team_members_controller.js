import { Controller } from "@hotwired/stimulus"

// The members on the Hold form (app/views/teams/_form.html.erb).
// "Tilføj" adds the person chosen in the dropdown as a row; "Fjern" takes a row away again.
// Each row has a hidden field, so the rows on the page are exactly the members that get saved.
// The team leader is always a member: choosing a leader adds them, and their "Fjern" is disabled.
export default class extends Controller {
  static targets = [ "list", "row", "template", "select", "empty", "count" ]
  static values = { leader: Number }

  add() {
    const option = this.selectTarget.selectedOptions[0]
    if (!option?.value) return

    this.addRow(option)
    this.selectTarget.value = ""
    this.refresh()
  }

  remove(event) {
    const row = event.currentTarget.closest("[data-team-members-target='row']")
    this.optionFor(row.dataset.userId)?.removeAttribute("hidden")
    this.optionFor(row.dataset.userId)?.removeAttribute("disabled")
    row.remove()
    this.refresh()
  }

  // Choosing a team leader puts them on the team. The old leader stays a member and can be removed again.
  leaderChanged(event) {
    this.leaderValue = Number(event.currentTarget.value) || 0
    if (this.leaderValue && !this.rowFor(this.leaderValue)) {
      const option = this.optionFor(this.leaderValue)
      if (option) this.addRow(option)
    }
    this.refresh()
  }

  // Private

  addRow(option) {
    const row = this.templateTarget.content.firstElementChild.cloneNode(true)
    row.dataset.userId = option.value
    row.querySelector("input[type=hidden]").value = option.value
    row.querySelector("[data-field='name']").textContent = option.dataset.name
    row.querySelector("[data-field='initials']").textContent = option.dataset.initials

    // Keep the list in name order.
    const after = this.rowTargets.find(r => r.querySelector("[data-field='name']").textContent.localeCompare(option.dataset.name, "da") > 0)
    this.listTarget.insertBefore(row, after || null)

    option.setAttribute("hidden", "")
    option.setAttribute("disabled", "")
  }

  refresh() {
    this.rowTargets.forEach(row => {
      const isLeader = Number(row.dataset.userId) === this.leaderValue
      row.querySelector("[data-field='leader']").hidden = !isLeader
      row.querySelector("button").disabled = isLeader
    })
    const n = this.rowTargets.length
    this.countTarget.textContent = `${n} ${n === 1 ? "person" : "personer"}`
    this.emptyTarget.hidden = n > 0
  }

  rowFor(id) {
    return this.rowTargets.find(row => Number(row.dataset.userId) === Number(id))
  }

  optionFor(id) {
    return this.selectTarget.querySelector(`option[value="${id}"]`)
  }
}
