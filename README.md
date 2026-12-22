<p align="center">
  <img src="https://icpay.cloud/images/logo/icfalcon/icfalcon.png" alt="IcFalcon" width="280" />
</p>

<h1 align="center">IcFalcon</h1>

<p align="center">
  <strong>The Motoko framework for Internet Computer apps.</strong><br />
  Clone it, own your canister, ship with one CLI.
</p>

<p align="center">
  <a href="https://icpay.cloud/icfalcon">Website</a> ·
  <a href="docs/gettingStarted/README.md">Getting started</a> ·
  <a href="docs/README.md">Documentation</a> ·
  <a href="docs/guides/commands.md">CLI reference</a> ·
  <a href="AGENTS.md">Agent guide</a> ·
  <a href="https://github.com/prasangapokharel/icp-hub">icp-hub</a>
</p>

---

## Overview

IcFalcon is an open-source framework for Internet Computer applications: a production-shaped Motoko canister, a Next.js frontend with Internet Identity, and a global `falcon` CLI for scaffolding, testing, and deploying.

| Layer | Technology |
|---|---|
| Backend | Motoko `2.3.1` · `mo:core@2.7.2` · `api` → `service` → `repository` → `storage` |
| Frontend | Next.js `16.5` · shadcn/ui · `@icp-sdk/auth` + `@icp-sdk/core` · static export |
| Toolchain | `icp-cli` (`1.8+`, `dfx` fallback) · `mops 3.8+` (`--locked`, `verify`, `check-stable`) |
| Packages | [icp-hub](https://github.com/prasangapokharel/icp-hub) — 85+ Motoko packages via `falcon add pkg` |
| AI skills | `.agent/skills/` — 66 validated `*Standard` skills at [`.agent/SKILLS.md`](.agent/SKILLS.md) |

---

## What's included

| Feature | Where |
|---|---|
| **Wallet reference demo** | `/wallet` — register, deposit address, balance, send (confirm flow), tx history |
| **Finance packages** | `wallet`, `transfer`, `transaction`, `subaccount`, `ledger`, `icrc1`, `icrc2`, `ckbtc` |
| **AI-safe transfers** | `proposeTransfer` → human confirm → `executeTransfer` (idempotency + rate limits) |
| **Unit tests** | `backend/testing/` — run via `falcon b:test --local` |
| **Pre-deploy security gate** | `falcon a:s` / `falcon a:s --fix` — 4-stage gate (secrets, `inspect_message` + payload cap, rate limits, `400 GiB` stable / `1 GiB` Wasm, Rust, `_headers`/`_redirects`) |
| **Module & canister scaffold** | `falcon m:f <Name> [--orm]` & `falcon m:c <Name>` (Falcon Universe mesh) |
| **Agent skills** | 66 `*Standard` skills for layering, finance, deploy, stable storage, extensions |

---

## Prerequisites

- [icp-cli](https://internetcomputer.org/docs/building-apps/getting-started/install) (`npm install -g @icp-sdk/icp-cli`, or `dfx` as fallback)
- [mops](https://mops.one) (`3.8+`) — Motoko package manager & toolchain (`moc 2.3.1`)
- **Node.js 20+**
- **bash** — required by the `falcon` CLI

---

## Installation

**Option A — npm (recommended)**

```bash
npm create icfalcon@latest my-app
```

Installs the CLI, sets up backend + frontend, deploys locally, and starts the dev server at http://localhost:3000.

**Option B — git clone**

```bash
git clone https://github.com/icpaylabs/icfalcon.git
cd IcFalcon
./packages/falcon-cli/install.sh
falcon s:init
```

`./packages/falcon-cli/install.sh` links `falcon` to `~/.local/bin`. Ensure that directory is on your `PATH`.

---

## Quick start

```bash
./packages/falcon-cli/install.sh          # once — install falcon CLI
falcon s:init             # setup + local deploy + dev server
falcon b:test --local     # unit tests + canister build
falcon p:check --local    # skills validate + backend + frontend build
```

Open http://localhost:3000 — use **Wallet** on the home page or go to `/wallet`.

---

## CLI commands

Use `--local` for the local replica. Omit for mainnet (deploy commands ask for confirmation).

### Setup

| Command | Description |
|---|---|
| `falcon s:init` | Full project setup (mops, frontend, local deploy, dev server) |
| `falcon r:start --local` | Start local replica |
| `falcon r:stop --local` | Stop local replica |

### Backend

| Command | Description |
|---|---|
| `falcon b:test --local` | Run Motoko unit tests + build canister |
| `falcon b:build --local` | Build canister only |
| `falcon b:deploy --local` | Build + upgrade deploy |
| `falcon b:hash --local` | Module hash / canister info |
| `falcon b:logs --local` | Canister logs |

### Production & Security Gate

| Command | Description |
|---|---|
| `falcon a:c:m [--fix]` | Lint Motoko style, `mo:core`, layering & `<300`-line rule |
| `falcon a:s [--fix]` | 4-stage pre-deploy security & quality gate |
| `falcon p:check --local` | Validate skills + security gate + backend + frontend build |
| `falcon p:ship` | Security gate + mainnet deploy + frontend static export |
| `falcon sk:validate` | Validate `.agent/skills` structure and links |
| `falcon up` | Sync latest framework skills, scripts, and CLI |

### Scaffold & packages

| Command | Description |
|---|---|
| `falcon m:f <Name> [--orm]` | Scaffold full module (Map or 3NF FalconORM) |
| `falcon m:c <Name>` | Scaffold micro-canister wired to Falcon Universe |
| `falcon p:list` | List hub packages |
| `falcon add pkg <name>` | Install package to `backend/pkg/` |
| `falcon p:ls` | List installed packages |
| `falcon p:push <name>` | Copy local pkg to `hub/` for publishing |

### Canister, cycles & frontend

| Command | Description |
|---|---|
| `falcon c:ping --local` | Health ping |
| `falcon c:call <method> [args] --local` | Call canister method |
| `falcon c:sync` | Sync assets/headers without Wasm reinstall |
| `falcon y:fund` | Top up deployer cycles via terminal QR / ledger |
| `falcon f:dev` | Next.js dev server |
| `falcon f:build` | Static export build |

Full reference: [docs/guides/commands.md](docs/guides/commands.md)

---

## Wallet demo

End-to-end custodial wallet reference (Phase 3):

1. Log in with Internet Identity at `/wallet`
2. **Register wallet** — get deposit address (ICRC + legacy hex)
3. Fund the deposit address on local ledger (minter identity)
4. **Send ICP** — Review calls `proposeTransfer`, Confirm calls `executeTransfer`
5. View transaction history

Install finance packages in a new project:

```bash
falcon add pkg wallet
falcon add pkg transfer
falcon add pkg transaction
```

Skills: [`.agent/SKILLS.md`](.agent/SKILLS.md) → Money core · AI-safe transfers (`aiActionsStandard`).

---

## Testing

```bash
falcon b:test --local
```

Runs `backend/testing/` (pkg + service tests with `MockLedger`) then `icp build app`. Tests live in one folder:

```
backend/testing/
├── TestRunner.mo       # single entry — all tests
├── mocks/MockLedger.mo
├── pkg/                # pure logic tests
└── services/           # wallet + transfer invariant tests
```

Do not use `mops test` — tests are in `testing/`, not `test/`.

---

## Project structure

```
IcFalcon/
├── backend/
│   ├── src/            api, services, repositories, storage
│   ├── pkg/            hub packages (wallet, transfer, …)
│   ├── testing/        Motoko unit tests
│   └── scripts/        run-tests.sh
├── frontend/                   Next.js + II + /wallet
├── packages/falcon-cli/        falcon CLI, scripts, templates
├── packages/create-icfalcon/   npx create-icfalcon scaffolder
├── docs/                       Framework & architecture guides
├── .agent/skills/              66 AI task skills (*Standard)
├── falcon.yaml                 CLI config
├── AGENTS.md                   Contributor + AI agent map
└── hub/                        Separate repo (gitignored) — icp-hub clone
```

---

## Documentation

| Topic | Guide |
|---|---|
| First deploy | [docs/gettingStarted/README.md](docs/gettingStarted/README.md) |
| Canister design | [docs/backend/README.md](docs/backend/README.md) |
| UI and auth | [docs/frontend/README.md](docs/frontend/README.md) |
| CLI and templates | [docs/packages/falcon-cli/README.md](docs/packages/falcon-cli/README.md) |
| Hub packages | [docs/packages/README.md](docs/packages/README.md) |
| AI agents | [docs/agents/README.md](docs/agents/README.md) · [AGENTS.md](AGENTS.md) |
| Skill router | [.agent/SKILLS.md](.agent/SKILLS.md) |
| Command reference | [docs/guides/commands.md](docs/guides/commands.md) |

---

## Scaffold a module

```bash
falcon m:f Product
```

Creates storage, repository, validator, service, API mixin, types, frontend service, and panel. Wires `main.mo` automatically.

---

## Hub registry

Packages live in a separate repo: https://github.com/prasangapokharel/icp-hub

```bash
git clone https://github.com/prasangapokharel/icp-hub.git hub
falcon p:list
falcon add pkg wallet
```

Money packages (L2): `subaccount`, `ledger`, `icrc1`, `icrc2`, `wallet`, `transfer`, `transaction`, `ckbtc`.

---

## Contributing

1. Fork and branch from `main`.
2. Follow [AGENTS.md](AGENTS.md) and existing patterns.
3. Run before opening a PR:

```bash
falcon sk:validate
falcon b:test --local
falcon p:check --local
```

4. Hub package changes go to [icp-hub](https://github.com/prasangapokharel/icp-hub) separately.

---

## Security

- Mainnet deploy requires interactive terminal confirmation.
- Always upgrade production canisters with `--mode=upgrade`.
- Do not commit `.env`, `*.pem`, or `identity.json`.

---

## License

Source code in this repository is provided as-is for use and modification. Hub packages are licensed per their entries on [icp-hub](https://github.com/prasangapokharel/icp-hub).
