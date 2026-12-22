import { Controller } from "@hotwired/stimulus"

// The Statistik page:
// - "Pr. måned" / "Året indtil nu" switches between the two charts.
// - A category in the list is marked when it is picked. Its numbers are loaded into the turbo frame "category".
// - "Vis alle" shows the categories after the first ten.
// - Hovering anything with data-tip shows a small box with its numbers. The first line is bold.
//   The text is put in with textContent, never as HTML.
export default class extends Controller {
  static targets = [ "view", "tab", "tip", "category", "extra" ]

  show(event) {
    const name = event.currentTarget.dataset.view
    this.viewTargets.forEach(view => view.hidden = view.dataset.view !== name)
    this.tabTargets.forEach(tab => tab.setAttribute("aria-pressed", tab.dataset.view === name))
  }

  pick(event) {
    this.categoryTargets.forEach(link => link.setAttribute("aria-current", link === event.currentTarget))
  }

  toggleAll({ currentTarget }) {
    const open = currentTarget.getAttribute("aria-expanded") !== "true"
    currentTarget.setAttribute("aria-expanded", open)
    this.extraTargets.forEach(row => row.hidden = !open)
  }

  tip(event) {
    const lines = event.currentTarget.dataset.tip.split("\n")
    const box = this.tipTarget
    box.replaceChildren(...lines.map((line, i) => {
      const el = document.createElement(i === 0 ? "b" : "span")
      el.className = "block"
      el.textContent = line
      return el
    }))
    box.hidden = false
    this.move(event)
  }

  move(event) {
    const box = this.tipTarget
    if (box.hidden) return
    const { width, height } = box.getBoundingClientRect()
    let x = event.clientX + 14
    let y = event.clientY + 14
    if (x + width > window.innerWidth - 8) x = event.clientX - width - 14
    if (y + height > window.innerHeight - 8) y = event.clientY - height - 14
    box.style.left = `${x}px`
    box.style.top = `${y}px`
  }

  hide() {
    this.tipTarget.hidden = true
  }
}
