# Roadmap: On-Chain GitHub Deployer ("Vercel for ICP")

A production architecture & implementation blueprint for a **zero-config on-chain deployment platform** where users paste a GitHub repository URL, optionally add `.env` / `.env.local` variables, and deploy directly to **Internet Computer (ICP)** canisters.

---

## 1. System Architecture

```text
┌──────────────────────────────────────────────────────────────────────────┐
│ 1. Control Plane (Next.js Dashboard + API + 3NF DB)                      │
│    • GitHub OAuth / Repo Picker     • Encrypted .env Vault (AES-256-GCM) │
│    • Stack Detector Preview         • ICPay Cycles Billing & Top-Up      │
│    • Real-Time Build Log Stream     • Deployment History & Rollbacks     │
└───────────────────────────────────┬──────────────────────────────────────┘
                                    │ Enqueue Build Job
                                    ▼
┌──────────────────────────────────────────────────────────────────────────┐
│ 2. Ephemeral Build Sandbox (Isolated Docker / Firecracker / Fly Machine) │
│    • Shallow git clone (branch / commit SHA)                             │
│    • Auto-detect package manager (npm / pnpm / yarn / bun) + Node ver    │
│    • Auto-detect framework (Next.js, Vite, Astro, Static, IcFalcon)      │
│    • Inject public .env at build time → Run build → Output out/ or dist/ │
│    • Inject default .ic-assets.json5 if missing → Destroy container      │
└───────────────────────────────────┬──────────────────────────────────────┘
                                    │ Built Artifact + Manifest
                                    ▼
┌──────────────────────────────────────────────────────────────────────────┐
│ 3. ICP Canister Orchestrator (@icp-sdk/core + Asset Canister API)        │
│    • Provision Asset Canister (or reuse existing + top up cycles)        │
│    • Upload files in parallel via create_batch → create_chunk → commit   │
│    • If IcFalcon repo: also upgrade Motoko .wasm canister                │
│    • Attach <project>.platform.app subdomain or custom domain (ACME SSL) │
└──────────────────────────────────────────────────────────────────────────┘
```

---

## 2. Phase 1 — GitHub Intake & Stack Auto-Detector

### 2.1 Repo Inspection (Pre-Build Preview)
Before starting a container, fetch `package.json`, lockfiles, and config files via GitHub API (or shallow clone) to auto-fill the deploy form:

| Detected Signal | Framework | Default Install | Default Build | Output Dir |
|---|---|---|---|---|
| `falcon.yaml` + `icp.yaml` | **IcFalcon Full-Stack** | `npm ci --prefix frontend` | `icp build` + `next build` | `frontend/out` + `.wasm` |
| `"next"` in `package.json` | **Next.js** | Lockfile-based | `npm run build` | `out` |
| `"astro"` in `package.json` | **Astro** | Lockfile-based | `npm run build` | `dist` |
| `"vite"` in `package.json` | **Vite (React/Vue/Svelte)** | Lockfile-based | `npm run build` | `dist` |
| `"react-scripts"` in `package.json` | **Create React App** | Lockfile-based | `npm run build` | `build` |
| `index.html` at root (no `package.json`) | **Plain Static HTML** | None | None | `.` |

### 2.2 Package Manager & Monorepo Detection
* **Package Manager:**
  * `pnpm-lock.yaml` → `pnpm install --frozen-lockfile`
  * `yarn.lock` → `yarn install --frozen-lockfile`
  * `bun.lockb` / `bun.lock` → `bun install --frozen-lockfile`
  * `package-lock.json` → `npm ci`
* **Monorepo Support:** Optional `rootDirectory` field (e.g., `apps/web` or `frontend`).
* **Node Version:** Read `.nvmrc`, `.node-version`, or `package.json` `"engines.node"` (default Node `22`).

### 2.3 Next.js Static Export Compatibility Guard
Check `next.config.{js,mjs,ts}` before building:
* If `output: "export"` is present → **Ready for on-chain Asset Canister**.
* If `output: "export"` is **missing**:
  * Scan for `/app/api/` routes, `"use server"`, or `cookies()` / `headers()` SSR usage.
  * If none found: offer a one-click **"Auto-configure static export"** toggle for the build sandbox.
  * If SSR/API routes are found: show a clear pre-build warning explaining that server routes must move to Supabase Edge Functions or a Motoko canister.

---

## 3. Phase 2 — `.env` / `.env.local` & Secret Security

### 3.1 Input UX
* Users can either **paste a raw `.env` / `.env.local` block** (auto-parsed into key/value rows) or add rows individually.
* Scope tags per variable: `Production`, `Preview`, or `All`.

### 3.2 Encryption & Build Isolation
* Encrypt values at rest using **AES-256-GCM** (per-project data key or KMS).
* Decrypt **only** inside the ephemeral build sandbox memory/tmp `.env.local`, then wipe container immediately after upload.
* Never echo `.env` values in build logs (mask any accidental matches).

### 3.3 Secret-Leak Scanner (Critical Safety Check)
Because static/on-chain frontends ship JS to the user's browser:
* Allow and highlight safe client prefixes: `NEXT_PUBLIC_*`, `VITE_*`, `PUBLIC_*`, `REACT_APP_*`.
* **Warn/block** dangerous server-secret names if marked for client bundling: `SUPABASE_SERVICE_ROLE_KEY`, `STRIPE_SECRET_KEY`, `OPENAI_API_KEY`, `DATABASE_URL`, `PRIVATE_KEY`, `JWT_SECRET`.

---

## 4. Phase 3 — Ephemeral Build Sandbox

1. **Isolation:** Run each build in an ephemeral container with strict limits (e.g., `2 vCPU`, `4 GB RAM`, `10 min` timeout, read-only rootfs except `/workspace`, no access to internal control-plane network).
2. **Real-Time Logs:** Stream stdout/stderr line-by-line via SSE/WebSocket to the dashboard with timestamps and phase badges (`Cloning` → `Installing` → `Building` → `Uploading to ICP`).
3. **Asset Config Injection:** If the built output lacks `.ic-assets.json5`, auto-inject a production-ready default:
   * Immutable long-cache (`max-age=31536000, immutable`) for hashed `/_next/static/*` and `/assets/*`.
   * Revalidate (`no-cache`) for `*.html`, `sitemap.xml`, `robots.txt`, `llms.txt`.
   * Security headers (`X-Content-Type-Options: nosniff`, `Referrer-Policy: strict-origin-when-cross-origin`).
   * Clean `404.html` / SPA fallback handling.

---

## 5. Phase 4 — On-Chain ICP Canister Orchestrator

### 5.1 Asset Canister Provisioning & Cycles
* **New Project:** Platform creates a fresh ICP canister, installs the standard **IC Asset Canister** Wasm, and sets the platform orchestrator + user's Principal as controllers (so the user always retains ownership).
* **Cycles Funding (ICPay):**
  * User pays via **ICPay** (ICP, ckBTC, USDC, or card) → orchestrator converts/tops up cycles onto the project canister.
  * Background monitor checks cycle balance and alerts before freeze threshold.

### 5.2 Atomic Chunked Upload (`create_batch` → `commit_batch`)
1. Walk output directory (`out/` or `dist/`), compute SHA-256 of each file, and skip unchanged files already in the Asset Canister (`list()` diff) for **ultra-fast incremental redeploys**.
2. Call `create_batch()` on the Asset Canister.
3. Upload new/changed files in parallel chunks (`<= 1.9 MB` per chunk) via `create_chunk()`.
4. Call `commit_batch()` atomically (sets assets + deletes removed files in one update call — zero downtime, zero half-deployed states).
5. Record the committed asset manifest hash on the `Deployment` record for **1-click instant rollback** to previous commits.

---

## 6. Phase 5 — Domains & Git Auto-Deploy

* **Instant Subdomain:** Every project immediately gets `<project-slug>.<platform-domain>` (wildcard DNS + Boundary Node / gateway routing).
* **Custom Domains:** Users add `app.theirdomain.com` → platform verifies `CNAME` / `_canister-id` TXT record and registers the domain with the IC Boundary Node REST API for automatic **ACME SSL**.
* **Git Push Auto-Deploy:** Optional GitHub App installation triggers automatic builds on `push` to `main`, plus ephemeral **Preview Canisters** for Pull Requests (auto-deleted when PR closes).

---

## 7. Control Plane 3NF Database Schema

```text
users               (id, email, github_id, principal, created_at)
projects            (id, user_id, name, slug, repo_url, branch, root_dir, framework, build_cmd, output_dir, auto_deploy)
project_canisters   (id, project_id, canister_id, network, cycles_balance, last_checked_at)
env_vars            (id, project_id, key, value_encrypted, scope, is_public_prefix, updated_at)
deployments         (id, project_id, commit_sha, commit_msg, status, asset_count, duration_ms, live_url, created_at)
deployment_logs     (id, deployment_id, seq, level, message, created_at)
domains             (id, project_id, hostname, ssl_status, verified_at)
```

---

## 8. Phased Delivery Milestones

| Milestone | Scope | Outcome |
|---|---|---|
| **M1 — Static & Next.js MVP** | Paste public GitHub URL, auto-detect stack, inject `.env`, build in Docker, upload to ICP Asset Canister, stream logs | Working `GitHub URL → On-Chain URL` deploy |
| **M2 — Auth, Cycles & Domains** | User accounts, ICPay cycles top-up, encrypted `.env` vault + secret scanner, custom domain SSL | Production-ready self-serve hosting |
| **M3 — GitHub App & Previews** | Private repos, auto-deploy on `git push`, PR preview canisters, 1-click deployment rollback | Full Vercel-class DX on ICP |
| **M4 — Full-Stack IcFalcon** | Auto-detect `falcon.yaml` and deploy both Motoko `.wasm` (upgrade mode) + Next.js Asset Canister | Complete full-stack on-chain PaaS |
