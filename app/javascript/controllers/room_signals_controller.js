import { Controller } from "@hotwired/stimulus"
import { cable } from "@hotwired/turbo-rails"

const TYPING_SEND_INTERVAL = 4000
const TYPING_DISPLAY_TIME = 5000

export default class extends Controller {
  static targets = ["typing"]
  static values = { roomSlug: String }

  async connect() {
    const token = Symbol()
    this.token = token
    this.clientId = crypto.randomUUID?.() ?? String(Math.random()).slice(2)
    this.typers = new Map()
    this.lastTypingSentAt = 0

    try {
      const subscription = await cable.subscribeTo(
        { channel: "RoomSignalsChannel", room_slug: this.roomSlugValue },
        {
          received: (data) => {
            if (this.token !== token) return
            if (data.type === "typing") this.showTyping(data)
          }
        }
      )

      if (this.token !== token) {
        subscription.unsubscribe()
        return
      }
      this.subscription = subscription
    } catch {
      if (this.token === token) {
        console.log("Room signals are unavailable.")
      }
    }
  }

  disconnect() {
    this.token = null
    this.subscription?.unsubscribe()
    this.subscription = null
    window.clearTimeout(this.noticeTimer)
    this.typers.forEach(({ timer }) => window.clearTimeout(timer))
    this.typers.clear()
    this.typingTarget.textContent = ""
  }

  typing(event) {
    if (event.target.id !== "message_body" || event.target.value.trim() === "") return

    const name = this.element.querySelector("#message_author_name")?.value.trim()
    const now = Date.now()
    if (!name || now - this.lastTypingSentAt < TYPING_SEND_INTERVAL) return

    this.lastTypingSentAt = now
    this.subscription?.perform("typing", { name, client: this.clientId })
  }

  showTyping({ name, client }) {
    if (client === this.clientId) return

    window.clearTimeout(this.typers.get(client)?.timer)
    const timer = window.setTimeout(() => {
      this.typers.delete(client)
      this.renderTyping()
    }, TYPING_DISPLAY_TIME)
    this.typers.set(client, { name, timer })
    this.renderTyping()
  }

  renderTyping() {
    const names = [...new Set([...this.typers.values()].map((typer) => typer.name))]
    if (names.length === 0) this.typingTarget.textContent = ""
    else if (names.length === 1) this.typingTarget.textContent = `${names[0]} is typing…`
    else if (names.length === 2) this.typingTarget.textContent = `${names[0]} and ${names[1]} are typing…`
    else this.typingTarget.textContent = "Several people are typing…"
  }
}
