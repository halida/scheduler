// Entry point for the build script in your package.json
import "@hotwired/turbo-rails"
import "./controllers"
import * as bootstrap from "bootstrap"

// (Re)initialize Bootstrap tooltips/popovers. Frame loads (search, modal,
// pagination) inject new DOM after turbo:load, so listen to both events.
// getOrCreateInstance makes re-initialization on repeated events safe.
function initBootstrapEnhancements() {
  document
    .querySelectorAll('[data-bs-toggle="tooltip"]')
    .forEach((el) => bootstrap.Tooltip.getOrCreateInstance(el))
  document
    .querySelectorAll('[data-bs-toggle="popover"]')
    .forEach((el) => bootstrap.Popover.getOrCreateInstance(el))
}

document.addEventListener("turbo:load", initBootstrapEnhancements)
document.addEventListener("turbo:frame-load", initBootstrapEnhancements)
