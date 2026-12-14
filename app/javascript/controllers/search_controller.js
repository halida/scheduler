import { Controller } from "@hotwired/stimulus"

// Auto-submits GET search forms. Text inputs debounce (typing), selects and
// date inputs submit immediately. Forms live inside a Turbo Frame, so the
// submission only refreshes the frame instead of reloading the page.
export default class extends Controller {
  debounced() {
    clearTimeout(this._timer)
    this._timer = setTimeout(() => this.element.requestSubmit(), 400)
  }

  submit() {
    clearTimeout(this._timer)
    this.element.requestSubmit()
  }

  disconnect() {
    clearTimeout(this._timer)
  }
}
