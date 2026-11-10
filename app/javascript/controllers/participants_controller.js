import { Controller } from "@hotwired/stimulus"

// Participant picker on the incident form.
// The checkboxes do the real work; this adds search, "Vælg alle" per team
// and the list of chosen people at the top.
export default class extends Controller {
  static targets = [ "checkbox", "person", "team", "selected", "count", "search", "noHits" ]

  connect() {
    this.update()
  }

  update() {
    const chosen = this.checkboxTargets.filter((box) => box.checked)
    const any = chosen.length > 0

    this.countTarget.textContent = `${chosen.length} valgt`
    this.countTarget.classList.toggle("bg-red-50", any)
    this.countTarget.classList.toggle("text-red-700", any)
    this.countTarget.classList.toggle("bg-slate-100", !any)
    this.countTarget.classList.toggle("text-slate-500", !any)

    this.selectedTarget.replaceChildren(...(any ? chosen.map((box) => this.chip(box)) : [ this.emptyText() ]))

    this.teamTargets.forEach((team) => {
      const boxes = [ ...team.querySelectorAll("input[type=checkbox]") ]
      team.querySelector("button").textContent = boxes.every((box) => box.checked) ? "Fravælg alle" : "Vælg alle"
    })
  }

  toggleTeam(event) {
    const team = event.currentTarget.closest("[data-participants-target='team']")
    const boxes = [ ...team.querySelectorAll("[data-participants-target='person']:not([hidden]) input[type=checkbox]") ]
    const allChosen = boxes.every((box) => box.checked)
    boxes.forEach((box) => { box.checked = !allChosen })
    this.update()
  }

  remove(event) {
    const box = this.checkboxTargets.find((b) => b.value === event.currentTarget.dataset.userId)
    if (box) box.checked = false
    this.update()
    this.searchTarget.focus()
  }

  filter() {
    const query = this.searchTarget.value.trim().toLowerCase()
    let hits = 0

    this.teamTargets.forEach((team) => {
      let visible = 0
      team.querySelectorAll("[data-participants-target='person']").forEach((person) => {
        const match = query === "" || person.dataset.search.includes(query)
        person.hidden = !match
        if (match) visible++
      })
      team.hidden = visible === 0
      hits += visible
    })

    this.noHitsTarget.hidden = hits > 0
  }

  // Enter in the search field should not submit the form.
  ignoreEnter(event) {
    event.preventDefault()
  }

  chip(box) {
    const button = document.createElement("button")
    button.type = "button"
    button.dataset.action = "participants#remove"
    button.dataset.userId = box.value
    button.setAttribute("aria-label", `Fjern ${box.dataset.name}`)
    button.className = "group inline-flex items-center gap-1.5 rounded-full bg-white py-1 pl-1 pr-1.5 font-semibold text-slate-900 ring-1 ring-inset ring-slate-200 hover:ring-red-300 cursor-pointer"

    const avatar = document.createElement("span")
    avatar.className = `grid h-6 w-6 place-items-center rounded-full text-[9px] font-bold ${box.dataset.color}`
    avatar.textContent = box.dataset.initials

    const name = document.createElement("span")
    name.textContent = box.dataset.name

    const cross = document.createElement("span")
    cross.className = "grid h-[18px] w-[18px] place-items-center rounded-full text-slate-400 group-hover:bg-red-50 group-hover:text-red-600"
    cross.setAttribute("aria-hidden", "true")
    cross.textContent = "×"

    button.append(avatar, name, cross)
    return button
  }

  emptyText() {
    const text = document.createElement("span")
    text.className = "text-slate-400"
    text.textContent = "Ingen deltagere valgt endnu."
    return text
  }
}
