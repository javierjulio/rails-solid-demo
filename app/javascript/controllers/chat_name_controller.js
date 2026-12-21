import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["input"]

  connect() {
    try {
      if (this.inputTarget.value === "") {
        this.inputTarget.value = sessionStorage.getItem("chat_name") || ""
      }
    } catch {
      // The form still works when browser storage is blocked.
    }
  }

  remember() {
    try {
      sessionStorage.setItem("chat_name", this.inputTarget.value)
    } catch {
      // The current input can still be submitted.
    }
  }
}
