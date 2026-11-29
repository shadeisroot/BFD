import { Controller } from "@hotwired/stimulus"

// The image slider at the top of the Forside. Shows one slide at a time, with ‹ › arrows and dots.
// It moves on by itself every 6 seconds, but not while the mouse is over it, while you use it with the keyboard,
// or when the person has asked for less motion. With one slide there is nothing to move.
export default class extends Controller {
  static targets = ["slide", "dot"]
  static values = { interval: { type: Number, default: 6000 } }

  connect() {
    this.index = 0
    this.paused = false
    this.show(0)
    const reduced = window.matchMedia("(prefers-reduced-motion: reduce)").matches
    if (this.slideTargets.length > 1 && !reduced) {
      this.timer = setInterval(() => { if (!this.paused) this.show(this.index + 1) }, this.intervalValue)
    }
  }

  disconnect() {
    clearInterval(this.timer)
  }

  next() { this.show(this.index + 1) }
  previous() { this.show(this.index - 1) }
  pick(event) { this.show(Number(event.currentTarget.dataset.index)) }

  pause() { this.paused = true }
  resume() { this.paused = false }

  keydown(event) {
    if (event.key === "ArrowRight") this.next()
    if (event.key === "ArrowLeft") this.previous()
  }

  show(index) {
    const count = this.slideTargets.length
    if (count === 0) return
    this.index = (index + count) % count

    this.slideTargets.forEach((slide, i) => {
      const on = i === this.index
      slide.classList.toggle("opacity-100", on)
      slide.classList.toggle("opacity-0", !on)
      slide.classList.toggle("pointer-events-none", !on)
      slide.setAttribute("aria-hidden", String(!on))
    })
    this.dotTargets.forEach((dot, i) => {
      const on = i === this.index
      dot.setAttribute("aria-selected", String(on))
      dot.classList.toggle("w-6", on)
      dot.classList.toggle("bg-white", on)
      dot.classList.toggle("w-2", !on)
      dot.classList.toggle("bg-white/50", !on)
    })
  }
}
