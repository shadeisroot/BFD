import { Controller } from "@hotwired/stimulus"

// The members on the Hold form (app/views/teams/_form.html.erb).
// "Tilføj" adds the person chosen in the dropdown as a row; "Fjern" takes a row away again.
// Each row has a hidden field, so the rows on the page are exactly the members that get saved.
// People with the Holdleder role are marked "Holdleder": they are the team's leaders (a team can have several).
export default class extends Controller {
  static targets = [ "list", "row", "template", "select", "empty", "count" ]

  add() {
    const option = this.selectTarget.selectedOptions[0]
    if (!option?.value) return

    this.addRow(option)
    this.selectTarget.value = ""
    this.refresh()
  }

  remove(event) {
    const row = event.currentTarget.closest("[data-team-members-target='row']")
    const option = this.optionFor(row.dataset.userId)
    option?.removeAttribute("hidden")
    option?.removeAttribute("disabled")
    row.remove()
    this.refresh()
  }

  // Private

  addRow(option) {
    const row = this.templateTarget.content.firstElementChild.cloneNode(true)
    row.dataset.userId = option.value
    row.dataset.leader = option.dataset.leader
    row.querySelector("input[type=hidden]").value = option.value
    row.querySelector("[data-field='name']").textContent = option.dataset.name
    row.querySelector("[data-field='initials']").textContent = option.dataset.initials
    row.querySelector("[data-field='leader']").hidden = option.dataset.leader !== "true"

    // Keep the list in name order.
    const after = this.rowTargets.find(r => r.querySelector("[data-field='name']").textContent.localeCompare(option.dataset.name, "da") > 0)
    this.listTarget.insertBefore(row, after || null)

    option.setAttribute("hidden", "")
    option.setAttribute("disabled", "")
  }

  refresh() {
    const n = this.rowTargets.length
    const leaders = this.rowTargets.filter(row => !row.querySelector("[data-field='leader']").hidden).length
    this.countTarget.textContent = `${n} ${n === 1 ? "person" : "personer"} · ${leaders} ${leaders === 1 ? "holdleder" : "holdledere"}`
    this.emptyTarget.hidden = n > 0
  }

  optionFor(id) {
    return this.selectTarget.querySelector(`option[value="${id}"]`)
  }
}
