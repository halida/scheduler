import { Controller } from "@hotwired/stimulus"

// Live preview for Routine cron expressions: debounces edits to the config
// fields, asks the server to parse them (the server owns cron + timezone
// semantics via Scheduler::Schedule) and renders the human description plus
// the next few run times, or the validation error.
export default class extends Controller {
  static targets = ["config", "timezone", "modify", "preset", "output"]
  static values = { url: String }

  connect() {
    if (this.hasConfigTarget && this.configTarget.value.trim() !== "") {
      this.preview()
    }
  }

  schedule() {
    // Manual edits mean the value no longer matches any preset.
    if (this.hasPresetTarget && this.hasConfigTarget &&
        this.presetTarget.value !== "" &&
        this.presetTarget.value !== this.configTarget.value.trim()) {
      this.presetTarget.value = ""
    }
    clearTimeout(this._timer)
    this._timer = setTimeout(() => this.preview(), 400)
  }

  applyPreset() {
    if (!this.hasPresetTarget || !this.hasConfigTarget) return
    const value = this.presetTarget.value
    if (value) {
      this.configTarget.value = value
      this.preview()
    }
  }

  async preview() {
    if (!this.hasConfigTarget || !this.hasOutputTarget) return
    const token = document.querySelector('meta[name="csrf-token"]')?.content
    try {
      const response = await fetch(this.urlValue, {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "X-CSRF-Token": token || "",
        },
        body: JSON.stringify({
          config: this.configTarget.value,
          timezone: this.hasTimezoneTarget ? this.timezoneTarget.value : "",
          modify: this.hasModifyTarget ? this.modifyTarget.value : "",
        }),
      })
      const data = await response.json()
      this.render(data)
    } catch (e) {
      this.outputTarget.textContent = "Preview failed."
    }
  }

  render(data) {
    this.outputTarget.replaceChildren()
    if (data.error) {
      const alert = document.createElement("div")
      alert.className = "alert alert-danger mb-0"
      alert.textContent = data.error
      this.outputTarget.append(alert)
      return
    }
    if (data.description) {
      const desc = document.createElement("div")
      desc.className = "fw-semibold mb-1"
      desc.textContent = data.description
      this.outputTarget.append(desc)
    }
    if (data.next_runs && data.next_runs.length) {
      const label = document.createElement("div")
      label.className = "text-muted small"
      label.textContent = "Next runs:"
      this.outputTarget.append(label)
      const list = document.createElement("ul")
      list.className = "mb-0 small font-monospace"
      data.next_runs.forEach((run) => {
        const item = document.createElement("li")
        item.textContent = run
        list.append(item)
      })
      this.outputTarget.append(list)
    }
  }

  disconnect() {
    clearTimeout(this._timer)
  }
}
