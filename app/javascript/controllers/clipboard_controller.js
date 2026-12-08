import { Controller } from "@hotwired/stimulus"

// A "Kopiér" button: copies the text in the source target. If the browser won't copy, the text is selected instead.
export default class extends Controller {
  static targets = [ "source", "button" ]

  copy() {
    const text = this.sourceTarget.textContent.trim()
    navigator.clipboard?.writeText(text).then(() => this.copied(), () => this.select()) ?? this.select()
  }

  copied() {
    this.buttonTarget.textContent = "Kopieret"
    setTimeout(() => { this.buttonTarget.textContent = "Kopiér" }, 1500)
  }

  select() {
    const range = document.createRange()
    range.selectNodeContents(this.sourceTarget)
    window.getSelection().removeAllRanges()
    window.getSelection().addRange(range)
  }
}
