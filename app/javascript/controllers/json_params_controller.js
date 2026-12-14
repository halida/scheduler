import { Controller } from "@hotwired/stimulus"

// Live JSON syntax feedback for parameters_text fields. The server-side
// validation in HasParameters stays authoritative; this only gives instant
// feedback while typing and offers one-click formatting.
export default class extends Controller {
  static targets = ["input", "hint"]

  validate() {
    if (!this.hasInputTarget) return
    const text = this.inputTarget.value.trim()
    if (!this.hasHintTarget) return
    if (text === "") {
      this.hintTarget.textContent = "Empty means no parameters."
      this.hintTarget.className = "form-text"
      return
    }
    try {
      JSON.parse(text)
      this.hintTarget.textContent = "Valid JSON."
      this.hintTarget.className = "form-text text-success"
    } catch (e) {
      this.hintTarget.textContent = `Invalid JSON: ${e.message}`
      this.hintTarget.className = "form-text text-danger"
    }
  }

  format() {
    if (!this.hasInputTarget) return
    try {
      this.inputTarget.value = JSON.stringify(JSON.parse(this.inputTarget.value), null, 2)
      this.inputTarget.dispatchEvent(new Event("input", { bubbles: true }))
    } catch (e) {
      this.validate()
    }
  }
}
