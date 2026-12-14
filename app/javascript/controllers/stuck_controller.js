import { Controller } from "@hotwired/stimulus"

// Marks a sticky element with data-stuck while it is stuck to the top of the screen, so it can get a shadow.
// The element sits at top: -1px, so once it is stuck its top pixel is out of view and it is no longer fully visible.
export default class extends Controller {
  connect() {
    this.observer = new IntersectionObserver(([entry]) => {
      this.element.toggleAttribute("data-stuck", entry.intersectionRatio < 1 && entry.boundingClientRect.top < 1)
    }, { threshold: [1] })
    this.observer.observe(this.element)
  }

  disconnect() {
    this.observer.disconnect()
  }
}
