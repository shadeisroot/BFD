import { Controller } from "@hotwired/stimulus"

// Kategori / type on the call-out form. The most used categories are buttons: one tap picks it in the list, and a
// second tap clears it. The picked one is red, also when it was chosen in the list.
// The category's name is also written into Beskrivelse, where more can be typed after it.
export default class extends Controller {
  static targets = ["select", "button", "description"]

  connect() {
    this.written = this.name
    this.show()
  }

  pick({ currentTarget }) {
    const id = currentTarget.dataset.id
    this.selectTarget.value = this.selectTarget.value === id ? "" : id
    this.change()
  }

  change() {
    this.describe()
    this.show()
  }

  // Swaps the last category's name for the new one and keeps what was typed after it.
  // A description that starts with something else is someone's own words, and is left alone.
  describe() {
    const text = this.descriptionTarget.value.trim()
    if (this.written ? text.startsWith(this.written) : !text) {
      this.descriptionTarget.value = `${this.name} ${text.slice(this.written.length).trim()}`.trim()
    }
    this.written = this.name
  }

  show() {
    for (const button of this.buttonTargets) {
      button.setAttribute("aria-pressed", button.dataset.id === this.selectTarget.value)
    }
  }

  // The picked category's name, "" when none is picked.
  get name() {
    return this.selectTarget.value && this.selectTarget.selectedOptions[0].text
  }
}
