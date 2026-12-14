import { Controller } from "@hotwired/stimulus"

// Toggles Bootstrap's color mode (data-bs-theme) and persists the choice.
// The initial value is applied by an inline script in the layout <head>
// before first paint, so `connect` only syncs the icons.
export default class extends Controller {
  static targets = ["moonIcon", "sunIcon"]

  connect() {
    this.sync()
  }

  toggle() {
    const next =
      document.documentElement.dataset.bsTheme === "dark" ? "light" : "dark"
    document.documentElement.dataset.bsTheme = next
    try {
      localStorage.setItem("scheduler-theme", next)
    } catch (e) {
      // storage unavailable (private mode): toggle still works for the session
    }
    this.sync()
  }

  sync() {
    const dark = document.documentElement.dataset.bsTheme === "dark"
    if (this.hasMoonIconTarget) this.moonIconTarget.classList.toggle("d-none", dark)
    if (this.hasSunIconTarget) this.sunIconTarget.classList.toggle("d-none", !dark)
  }
}
