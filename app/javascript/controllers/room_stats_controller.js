import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = {
    url: String,
    interval: { type: Number, default: 15000 }
  }

  initialize() {
    this.refresh = this.refresh.bind(this)
  }

  connect() {
    this.nextRefreshAt = performance.now() + this.intervalValue
    document.addEventListener("visibilitychange", this.refresh)
    this.refresh()
  }

  disconnect() {
    document.removeEventListener("visibilitychange", this.refresh)
    window.clearTimeout(this.timer)
  }

  refresh() {
    window.clearTimeout(this.timer)
    if (document.hidden)
      return

    const now = performance.now()
    const remaining = this.nextRefreshAt - now
    if (remaining <= 0 && !this.element.hasAttribute("busy")) {
      this.nextRefreshAt = now + this.intervalValue
      if (this.element.src) {
        this.element.reload()
      } else {
        this.element.src = this.urlValue
      }
    }

    this.timer = window.setTimeout(this.refresh, remaining > 0 ? remaining : this.intervalValue)
  }
}
