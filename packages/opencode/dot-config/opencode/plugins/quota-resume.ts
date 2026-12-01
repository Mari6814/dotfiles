import { Plugin } from "@opencode/plugin"

const WAIT_MS = 5 * 60 * 60 * 1000 + 30_000
const RATE_LIMIT_RE = /rate.?limit|quota exceeded|usage limit|429/i

type ScheduledResume = {
  timer: ReturnType<typeof setTimeout>
  resumeAt: number
}

const scheduled = new Map<string, ScheduledResume>()

function isRateLimitError(error: unknown): boolean {
  if (!error || typeof error !== "object") return false

  const err = error as {
    type?: unknown
    status?: unknown
    message?: unknown
  }

  if (err.type === "provider.rate-limit" || err.status === 429) {
    return true
  }

  const text = [
    typeof err.type === "string" ? err.type : "",
    typeof err.message === "string" ? err.message : "",
  ].join(" ")

  return RATE_LIMIT_RE.test(text)
}

export default Plugin.define({
  id: "quota-resume",

  async setup(ctx) {
    function clearSessionTimer(sessionID: string) {
      const existing = scheduled.get(sessionID)
      if (!existing) return
      clearTimeout(existing.timer)
      scheduled.delete(sessionID)
    }

    function scheduleResume(sessionID: string) {
      if (scheduled.has(sessionID)) return

      const resumeAt = Date.now() + WAIT_MS
      console.log(
        `[quota-resume] Rate limit detected for session ${sessionID}. ` +
          `Will attempt resume at ${new Date(resumeAt).toISOString()}`
      )

      const timer = setTimeout(async () => {
        scheduled.delete(sessionID)

        try {
          console.log(`[quota-resume] Resuming session ${sessionID}`)
          await ctx.session.prompt({
            sessionID,
            text:
              "Continue the interrupted task from where you stopped. " +
              "Inspect the previous conversation and current project " +
              "state before continuing. Do not repeat completed work.",
          })
        } catch (error) {
          console.error(
            `[quota-resume] Failed to resume session ${sessionID}:`,
            error
          )
        }
      }, WAIT_MS)

      scheduled.set(sessionID, { timer, resumeAt })
    }

    await ctx.session.hook("retry", (event: any) => {
      if (!isRateLimitError(event?.error)) return

      const sessionID =
        typeof event?.sessionID === "string" ? event.sessionID : undefined
      if (!sessionID) return

      // Stop built-in retries so OpenCode does not burn attempts while waiting.
      if (event.decision && typeof event.decision === "object") {
        event.decision = { retry: false }
      }

      scheduleResume(sessionID)
    })

    // Optional: clear pending timers if the session succeeds or is interrupted/deleted.
    for (const eventName of [
      "session.execution.succeeded",
      "session.execution.interrupted",
      "session.deleted",
    ]) {
      if (typeof ctx.session?.hook === "function") {
        await ctx.session.hook(eventName as any, (event: any) => {
          const sessionID =
            typeof event?.sessionID === "string" ? event.sessionID : undefined
          if (sessionID) {
            clearSessionTimer(sessionID)
          }
        })
      }
    }

    return () => {
      for (const sessionID of Array.from(scheduled.keys())) {
        clearSessionTimer(sessionID)
      }
    }
  },
})
