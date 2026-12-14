import { Controller } from "@hotwired/stimulus"

// Periodically morph-refreshes the page (Dashboard). Skipped while the tab
// is hidden or the user is interacting with a form/modal, so typing in the
// search box is never clobbered. Requires the layout's
// turbo-refresh-method=morph meta tag to preserve DOM state.
export default class extends Controller {
  static values = { interval: { type: Number, default: 60000 } }

  connect() {
    this.timer = setInterval(() => this.tick(), this.intervalValue)
  }

  disconnect() {
    clearInterval(this.timer)
  }

  tick() {
    if (document.visibilityState !== "visible") return
    if (this.element.querySelector("input:focus, select:focus, textarea:focus")) return
    if (document.querySelector(".modal.show")) return
    window.Turbo.visit(window.location.href, { action: "replace" })
  }
}
