import { Controller } from "@hotwired/stimulus"

// Live-updates relative-time labels ("in 2m 05s", "3m overdue", "5m ago")
// rendered by ApplicationHelper#countdown_span. The server renders the
// initial text, so the page is correct without JS; this only keeps the
// labels ticking between Turbo refreshes. The element carries the target
// time as an epoch in data-countdown-at, so no timezone handling is needed.
export default class extends Controller {
  connect() {
    this.tick()
    this.timer = setInterval(() => this.tick(), 1000)
  }

  disconnect() {
    clearInterval(this.timer)
  }

  tick() {
    const nowSeconds = Math.floor(Date.now() / 1000)
    this.element.querySelectorAll("[data-countdown-at]").forEach((el) => {
      const target = Number(el.dataset.countdownAt)
      if (!Number.isFinite(target)) return
      const diff = target - nowSeconds
      const pending = el.dataset.countdownPending === "true"
      el.textContent = diff >= 0
        ? `in ${formatInterval(diff)}`
        : `${formatInterval(-diff)} ${pending ? "overdue" : "ago"}`
    })
  }
}

// Mirrors ApplicationHelper#format_interval in Ruby.
function formatInterval(seconds) {
  if (seconds < 60) return `${seconds}s`
  if (seconds < 3600) {
    const minutes = Math.floor(seconds / 60)
    const rest = String(seconds % 60).padStart(2, "0")
    return `${minutes}m ${rest}s`
  }
  const hours = Math.floor(seconds / 3600)
  const minutes = String(Math.floor((seconds % 3600) / 60)).padStart(2, "0")
  return `${hours}h ${minutes}m`
}
