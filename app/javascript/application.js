// Entry point for the build script in your package.json
import "@hotwired/turbo-rails"
import "./controllers"
import * as bootstrap from "bootstrap"

// (Re)initialize Bootstrap enhancements. Frame loads (search, modal,
// pagination) and Turbo morph refreshes inject new DOM after turbo:load,
// so listen to all of these events. getOrCreateInstance makes
// re-initialization on repeated events safe.
function initBootstrapEnhancements() {
  document
    .querySelectorAll('[data-bs-toggle="tooltip"]')
    .forEach((el) => bootstrap.Tooltip.getOrCreateInstance(el))
  document
    .querySelectorAll('[data-bs-toggle="popover"]')
    .forEach((el) => bootstrap.Popover.getOrCreateInstance(el))
  // Dropdowns inside .table-responsive get clipped by the wrapper's
  // overflow when positioned absolute. Pre-create their instances with
  // Popper's fixed strategy so menus are positioned against the viewport
  // and escape the clipping. (Pre-creating matters: Bootstrap creates a
  // default instance on first click, after which config changes are
  // ignored.)
  document
    .querySelectorAll('.table-responsive [data-bs-toggle="dropdown"]')
    .forEach((el) =>
      bootstrap.Dropdown.getOrCreateInstance(el, {
        popperConfig: { strategy: "fixed" },
      }),
    )
}

document.addEventListener("turbo:load", initBootstrapEnhancements)
document.addEventListener("turbo:frame-load", initBootstrapEnhancements)
document.addEventListener("turbo:render", initBootstrapEnhancements)
