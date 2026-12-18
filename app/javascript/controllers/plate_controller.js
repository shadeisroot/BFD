import { Controller } from "@hotwired/stimulus"

// The number plate field on the vehicle form. Letters become capitals, and other signs are dropped.
// A normal plate (2 letters and 5 numbers) gets its spaces once it is complete: "ab12345" becomes "AB 12 345".
// A custom plate (ønskenummerplade), e.g. "BRAND 1", keeps the spaces it is typed with.
// The server checks it too (Vehicle).
export default class extends Controller {
  format() {
    const field = this.element
    const clean = (text) => text.toUpperCase().replace(/[^A-ZÆØÅ0-9 ]/g, "")
    // At most 7 letters and numbers; the spaces between them don't count.
    let value = clean(field.value).match(/^ *(?:[^ ] *){0,7}/)[0]
    let cursor = Math.min(clean(field.value.slice(0, field.selectionStart)).length, value.length)

    const standard = value.replaceAll(" ", "").match(/^([A-Z]{2})(\d{2})(\d{3})$/)
    if (standard) {
      // Keep the cursor after the same letter or number when the spaces move.
      const typed = value.slice(0, cursor).replaceAll(" ", "").length
      value = standard.slice(1).join(" ")
      cursor = typed + (typed > 2 ? 1 : 0) + (typed > 4 ? 1 : 0)
    }

    field.value = value
    field.setSelectionRange(cursor, cursor)
  }
}
