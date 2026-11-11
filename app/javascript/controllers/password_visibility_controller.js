import { Controller } from "@hotwired/stimulus"

// The "Vis" button in a password field: shows the password as text, and hides it again.
export default class extends Controller {
  static targets = [ "input", "button" ]

  toggle() {
    const showing = this.inputTarget.type === "text"
    this.inputTarget.type = showing ? "password" : "text"
    this.buttonTarget.textContent = showing ? "Vis" : "Skjul"
    this.inputTarget.focus()
  }
}
