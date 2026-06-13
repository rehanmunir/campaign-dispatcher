import { Controller } from "@hotwired/stimulus"

// Adds and removes recipient rows on the campaign form.
export default class extends Controller {
  static targets = ["target", "template", "row"]

  add(event) {
    event.preventDefault()
    const html = this.templateTarget.innerHTML.replace(/NEW_RECORD/g, Date.now().toString())
    this.targetTarget.insertAdjacentHTML("beforeend", html)
  }

  remove(event) {
    event.preventDefault()
    const row = event.target.closest("[data-nested-form-target='row']")
    const idField = row.querySelector("input[name*='[id]']")

    if (idField) {
      // Persisted record: flag it for deletion and hide it so Rails gets _destroy.
      row.querySelector("input[name*='_destroy']").value = "1"
      row.style.display = "none"
    } else {
      row.remove()
    }
  }
}
