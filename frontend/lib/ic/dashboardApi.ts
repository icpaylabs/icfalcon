/**
 * Typed client for the five public IC Dashboard REST APIs:
 * - IC API (v3), Metrics API (v1), ICRC API (v1), Ledger API (v1), SNS API (v1).
 *
 * Enforces IC Dashboard API best practices:
 * - 30-second boundary node request timeout
 * - HTTP 429 Retry-After parsing + exponential backoff with jitter
 * - Explicit failure/empty states ("unknown" | "n/a" | "empty") instead of defaulting to 0
 * - Client-side Principal / Canister ID format validation to prevent 400 entity errors
 */

export const IC_DASHBOARD_APIS = {
  ic: "https://ic-api.internetcomputer.org/api/v3",
  metrics: "https://metrics-api.internetcomputer.org/api/v1",
  icrc: "https://icrc-api.internetcomputer.org/api/v1",
  ledger: "https://ledger-api.internetcomputer.org/api/v1",
  sns: "https://sns-api.internetcomputer.org/api/v1",
} as const

export type DashboardApiTarget = keyof typeof IC_DASHBOARD_APIS

export type DashboardFailureIndicator = "unknown" | "n/a"

export type DashboardResult<T> =
  | { status: "ok"; data: T }
  | { status: "empty" }
  | {
      status: "error"
      code: number
      message: string
      indicator: DashboardFailureIndicator
    }

export interface DashboardFetchOptions {
  api?: DashboardApiTarget
  timeoutMs?: number
  maxRetries?: number
  signal?: AbortSignal
}

const DEFAULT_TIMEOUT_MS = 30_000
const DEFAULT_MAX_RETRIES = 3
const PRINCIPAL_REGEX = /^[a-z0-9]{5}(-[a-z0-9]{5})*-[a-z0-9]{3}$/

export function isValidPrincipalText(value: string): boolean {
  return PRINCIPAL_REGEX.test(value.trim())
}

function parseRetryAfterMs(headerValue: string | null, attempt: number): number {
  if (headerValue) {
    const seconds = Number(headerValue)
    if (Number.isFinite(seconds) && seconds > 0) {
      return Math.min(seconds * 1000, 30_000)
    }
  }
  const base = 500 * 2 ** attempt
  const jitter = Math.floor(Math.random() * 250)
  return Math.min(base + jitter, 15_000)
}

function sleep(ms: number): Promise<void> {
  return new Promise((resolve) => setTimeout(resolve, ms))
}

function combineSignals(timeoutMs: number, external?: AbortSignal): AbortSignal {
  const timeoutSignal = AbortSignal.timeout(timeoutMs)
  if (!external) return timeoutSignal
  if ("any" in AbortSignal && typeof AbortSignal.any === "function") {
    return AbortSignal.any([timeoutSignal, external])
  }
  return timeoutSignal
}

export async function fetchDashboardApi<T>(
  path: string,
  options: DashboardFetchOptions = {},
): Promise<DashboardResult<T>> {
  const api = options.api ?? "ic"
  const timeoutMs = options.timeoutMs ?? DEFAULT_TIMEOUT_MS
  const maxRetries = options.maxRetries ?? DEFAULT_MAX_RETRIES
  const cleanPath = path.startsWith("/") ? path : `/${path}`
  const url = `${IC_DASHBOARD_APIS[api]}${cleanPath}`

  for (let attempt = 0; attempt <= maxRetries; attempt++) {
    try {
      const response = await fetch(url, {
        method: "GET",
        headers: { Accept: "application/json" },
        signal: combineSignals(timeoutMs, options.signal),
      })

      if (response.status === 429 && attempt < maxRetries) {
        const delayMs = parseRetryAfterMs(response.headers.get("Retry-After"), attempt)
        await sleep(delayMs)
        continue
      }

      if (response.status === 204) {
        return { status: "empty" }
      }

      if (!response.ok) {
        return {
          status: "error",
          code: response.status,
          message: `Dashboard API HTTP ${response.status}`,
          indicator: response.status === 400 || response.status === 404 ? "n/a" : "unknown",
        }
      }

      const data = (await response.json()) as T
      if (data === null || data === undefined) {
        return { status: "empty" }
      }
      if (Array.isArray(data) && data.length === 0) {
        return { status: "empty" }
      }

      return { status: "ok", data }
    } catch (err) {
      if (attempt < maxRetries && !(err instanceof DOMException && err.name === "AbortError")) {
        await sleep(parseRetryAfterMs(null, attempt))
        continue
      }
      const message = err instanceof Error ? err.message : "Dashboard API request failed"
      return {
        status: "error",
        code: 504,
        message,
        indicator: "unknown",
      }
    }
  }

  return {
    status: "error",
    code: 429,
    message: "Dashboard API rate limit exceeded",
    indicator: "unknown",
  }
}
