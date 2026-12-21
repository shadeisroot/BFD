import { Controller } from "@hotwired/stimulus"

// Køretøjer on a call-out with swaps: the buttons "Fra start" and "Fra 02:30" show who sat where at that time.
export default class extends Controller {
  static targets = [ "button", "panel" ]

  show(event) {
    const index = this.buttonTargets.indexOf(event.currentTarget)
    this.buttonTargets.forEach((button, i) => button.setAttribute("aria-pressed", i === index))
    this.panelTargets.forEach((panel, i) => { panel.hidden = i !== index })
  }
}
