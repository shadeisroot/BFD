import { Controller } from "@hotwired/stimulus"

// A box on top of the page (app/views/shared/_dialog.html.erb). The link that opens it loads it into the empty
// turbo frame "dialog", and closing it empties the frame again, so the same link works next time.
export default class extends Controller {
  connect() {
    this.element.open = false // not close(), which would run close below
    this.element.showModal()
  }

  cancel(event) {
    event.preventDefault()
    this.element.close()
  }

  // Runs however the box is closed: Annuller, Esc, or before Turbo keeps a copy of the page.
  close() {
    const frame = this.element.closest("turbo-frame")
    frame.removeAttribute("src")
    this.element.remove()
  }
}
