import { Controller } from "@hotwired/stimulus"
import { Modal } from "bootstrap"

// Opens the shared data modal after its Turbo Frame finishes loading.
// Links carry data-turbo-frame="data-modal-frame" (Turbo loads the fragment
// into the modal's frame); a plain data-bs-toggle="modal" on those links
// never fires because Turbo intercepts the click in the capture phase
// before Bootstrap's delegated handler runs.
export default class extends Controller {
  open() {
    Modal.getOrCreateInstance(this.element).show()
  }
}
