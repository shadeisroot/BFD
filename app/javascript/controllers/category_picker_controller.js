import { Controller } from "@hotwired/stimulus"

// The most used categories above Kategori / type on the call-out form. A button picks its category in the list,
// and a second tap clears it. The picked one is red, also when it was chosen in the list.
export default class extends Controller {
  static targets = ["select", "button"]

  connect() {
    this.show()
  }

  pick({ currentTarget }) {
    const id = currentTarget.dataset.id
    this.selectTarget.value = this.selectTarget.value === id ? "" : id
    this.show()
  }

  show() {
    for (const button of this.buttonTargets) {
      button.setAttribute("aria-pressed", button.dataset.id === this.selectTarget.value)
    }
  }
}
