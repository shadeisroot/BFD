import { Controller } from "@hotwired/stimulus"

// Shows and hides a part of the page, e.g. the "Er du sikker?" box under "Nulstil adgangskode".
// The button that opens it is hidden while the part is open, and focus moves into it.
export default class extends Controller {
  static targets = [ "button", "panel" ]

  open() {
    this.panelTarget.hidden = false
    this.buttonTarget.hidden = true
    this.panelTarget.querySelector("button, a, input")?.focus()
  }

  close() {
    this.panelTarget.hidden = true
    this.buttonTarget.hidden = false
    this.buttonTarget.focus()
  }
}
