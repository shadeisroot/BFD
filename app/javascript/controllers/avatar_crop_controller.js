import { Controller } from "@hotwired/stimulus"

// The Profilbillede card (users/_avatar_field). You pick a photo, drag and zoom it inside the circle, and the
// part inside the circle is cut out as a 400 × 400 JPG. That JPG replaces the picked file in the file field, so
// the form sends only the cut-out photo when it is saved.
const CIRCLE = 200 // px, the size of the circle on the page
const OUT = 400    // px, the size of the saved photo
const TYPES = ["image/jpeg", "image/png", "image/webp"]

export default class extends Controller {
  static targets = ["input", "circle", "image", "saved", "initials", "editor", "zoom", "removeButton", "removeField", "hint", "error"]
  static values = { maxSize: Number }

  // "Vælg billede" opens the file picker (the file field itself is hidden).
  choose() {
    this.inputTarget.click()
  }

  pick() {
    const file = this.inputTarget.files[0]
    if (!file) return
    this.errorTarget.hidden = true
    if (!TYPES.includes(file.type)) return this.fail("Vælg et JPG-, PNG- eller WEBP-billede.")
    if (file.size > this.maxSizeValue) return this.fail("Billedet er for stort. Det må højst fylde 10 MB.")

    const image = this.imageTarget
    image.onerror = () => this.fail("Billedet kunne ikke åbnes. Prøv et andet.")
    image.onload = () => {
      this.width = image.naturalWidth
      this.height = image.naturalHeight
      this.base = CIRCLE / Math.min(this.width, this.height) // the photo just covers the circle at zoom 1
      this.scale = 1
      this.x = (CIRCLE - this.width * this.base) / 2
      this.y = (CIRCLE - this.height * this.base) / 2
      this.zoomTarget.value = 1
      this.show(true)
      this.draw()
      this.export()
    }
    image.src = URL.createObjectURL(file)
  }

  // "Fjern billede": back to the initials. The photo is deleted when the form is saved.
  remove() {
    this.inputTarget.value = ""
    this.removeFieldTarget.value = "1"
    this.show(false)
    if (this.hasSavedTarget) this.savedTarget.hidden = true
    this.initialsTarget.hidden = false
    this.removeButtonTarget.hidden = true
    this.hintTarget.textContent = "Billedet fjernes, når du trykker Gem ændringer."
  }

  zoom() {
    const old = this.scale
    this.scale = Number(this.zoomTarget.value)
    // Zoom around the middle of the circle.
    const middle = CIRCLE / 2
    this.x = middle - (middle - this.x) * this.scale / old
    this.y = middle - (middle - this.y) * this.scale / old
    this.draw()
    this.exportSoon()
  }

  wheel(event) {
    if (!this.editing) return
    event.preventDefault()
    this.zoomTarget.value = Math.min(6, Math.max(1, this.scale - event.deltaY / 400))
    this.zoom()
  }

  grab(event) {
    if (!this.editing) return
    this.start = { pointerX: event.clientX, pointerY: event.clientY, x: this.x, y: this.y }
    this.circleTarget.setPointerCapture(event.pointerId)
  }

  drag(event) {
    if (!this.start) return
    this.x = this.start.x + event.clientX - this.start.pointerX
    this.y = this.start.y + event.clientY - this.start.pointerY
    this.draw()
  }

  drop() {
    if (!this.start) return
    this.start = null
    this.export()
  }

  // private

  show(editing) {
    this.editing = editing
    this.imageTarget.hidden = !editing
    this.editorTarget.hidden = !editing
    this.circleTarget.toggleAttribute("data-editing", editing)
    if (editing) {
      this.removeFieldTarget.value = "0"
      this.initialsTarget.hidden = true
      if (this.hasSavedTarget) this.savedTarget.hidden = true
      this.hintTarget.textContent = "Vælg billede igen for at bruge et andet."
    }
  }

  fail(message) {
    this.inputTarget.value = "" // don't send a file the server would refuse
    if (this.editing) {
      // Back to what was there before: the saved photo, or the initials.
      this.show(false)
      const saved = this.hasSavedTarget && this.removeFieldTarget.value !== "1"
      if (this.hasSavedTarget) this.savedTarget.hidden = !saved
      this.initialsTarget.hidden = saved
    }
    this.errorTarget.textContent = message
    this.errorTarget.hidden = false
  }

  // Keep the photo covering the whole circle: it can't be dragged so far that an edge shows.
  draw() {
    const size = this.base * this.scale
    this.x = Math.min(0, Math.max(CIRCLE - this.width * size, this.x))
    this.y = Math.min(0, Math.max(CIRCLE - this.height * size, this.y))
    this.imageTarget.style.transform = `translate(${this.x}px, ${this.y}px) scale(${size})`
  }

  exportSoon() {
    clearTimeout(this.timer)
    this.timer = setTimeout(() => this.export(), 150)
  }

  // Cut out what's in the circle and put it in the file field in place of the picked file.
  export() {
    const size = this.base * this.scale
    const canvas = document.createElement("canvas")
    canvas.width = canvas.height = OUT
    canvas.getContext("2d").drawImage(this.imageTarget, -this.x / size, -this.y / size, CIRCLE / size, CIRCLE / size, 0, 0, OUT, OUT)
    canvas.toBlob((blob) => {
      if (!blob || !this.editing) return
      const files = new DataTransfer()
      files.items.add(new File([ blob ], "profilbillede.jpg", { type: "image/jpeg" }))
      this.inputTarget.files = files.files
    }, "image/jpeg", 0.88)
  }
}
