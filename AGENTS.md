# IcFalcon

Internet Computer app framework: **Motoko 2.3.1** (`mo:core@2.7.2`) backend, **Next.js 16.5** static-export frontend (`@icp-sdk/core` + `@icp-sdk/auth`), **`icp-cli`** (`dfx` fallback), and **`falcon`** ops CLI.

## Framework Powers & Limits (Read This First)

- **Toolchain:** `moc 2.3.1` (EOP default; never pass `--default-persistent-actors`), `mo:core@2.7.2`, `mops 3.8.0` (`--locked`, `verify`, `check-stable`, `check-candid`, `lint`, `fmt`), `icp-cli 1.8+`, Node.js `20+`.
- **Architecture & ORM:** Strict 4-tier Motoko (`api/v1/ → services/ → repositories/ → storage/`), `<300` lines/file, `falcon m:f <Name> [--orm]` (FalconORM 3NF), `falcon m:c <Name>` (Falcon Universe multi-canister mesh).
- **Security & IC Caps (`falcon a:s` / `falcon a:s --fix`):**
  - `system func inspect` rejects anonymous callers and caps ingress payload (`Blob.size(arg) <= 1_048_576`).
  - Rate limiting (`pkg/rate-limit/limit.mo`: `check()` with `retryAfterSec`) + `Result.entityErr` / `Result.rateLimited` (`pkg/errors/result.mo`).
  - Bounded queries & HTTP (`pkg/http/http.mo`: `MAX_INGRESS_BYTES = 1_048_576`, `MAX_REPLY_BYTES = 2_097_152`, `clampLimit(limit)` `<= 100`) to stay below IC's **5B instruction**, **2 MiB ingress**, and **3 MiB reply** caps.
  - Canister memory: `--max-stable-pages 6553600` (`400 GiB` `Region` ceiling) and `wasm_memory_limit: 1gib` in `backend/canister.yaml`.
  - Frontend IC Dashboard REST client (`frontend/lib/ic/dashboardApi.ts`): `30s` timeout, `429 Retry-After` jitter backoff, explicit `"ok" | "empty" | "error"` (`"unknown" | "n/a"`) states.
  - Frontend static export (`output: "export"`, `inlineCss: false`), `frontend/public/_headers` (no IC-reserved headers), `frontend/public/_redirects` (`/* /index.html 200`).

## Quick start

```bash
npm i -g icfalcon            # or: ./packages/falcon-cli/install.sh
falcon s:init
```

## Scaffold & Ship

```bash
falcon m:f Order --orm       # scaffold 3NF ORM module (backend + frontend)
falcon m:c Trade             # scaffold micro-canister + Universe mesh
falcon a:c:m --fix           # Motoko style, mo:core, layering & syntax lint
falcon a:s --fix             # 4-stage pre-deploy security & quality gate
falcon b:test --local        # Motoko unit tests + icp build app
falcon p:check --local       # skills + security gate + backend + frontend build
falcon b:deploy --local      # local deploy (omit --local for mainnet)
falcon c:sync                # sync assets/headers without Wasm reinstall
falcon y:fund                # top up deployer cycles via QR / ledger
falcon up                    # update framework skills & CLI
```

## Packages (icp-hub)

```bash
falcon p:list
falcon add pkg wallet
falcon a:p dao
falcon p:ls
```

Hub: https://github.com/prasangapokharel/icp-hub

## Layout

| Path | Role |
|---|---|
| `backend/` | Motoko canister + `pkg/` |
| `frontend/` | Next.js + Internet Identity |
| `.agent/` | AI skills — start at [`.agent/SKILLS.md`](.agent/SKILLS.md) |
| `packages/falcon-cli/` | `falcon` CLI, scripts, templates |
| `packages/create-icfalcon/` | `npx create-icfalcon` project scaffolder |
| `docs/` | Framework & architecture guides |
| `falcon.yaml` | Command config |
| `hub/` | Package registry (gitignored — separate repo) |

## Agent skills map

Read [`.agent/SKILLS.md`](.agent/SKILLS.md) first — layered router (Foundation → Money → Extensions → Apps).

**Naming:** every folder under `.agent/skills/` ends with `Standard` (categories and leaf skills), e.g. `financeStandard/walletStandard`. YAML `name:` must match the folder name.

**Validate after skill edits:**

```bash
falcon sk:validate          # skills structure + links
falcon audit code:motoko    # Motoko code style, layering & syntax (or: falcon a:c:m)
falcon audit:security       # pre-deploy security & quality gate (or: falcon a:s / --fix)
falcon p:check --local      # skills + security gate + backend + frontend build
```

### Core tasks

| Task | Skill path |
|---|---|
| CLI commands & ops | `.agent/skills/commandStandard/SKILL.md` |
| New feature | `.agent/skills/integrationStandard/SKILL.md` |
| Scaffold CLI | `falcon m:f <Name>` |
| Code audit / linter | `falcon audit code:motoko` / `falcon a:c:m` |
| Layer rules | `.agent/skills/layeringStandard/SKILL.md` |
| Hub packages / modules | `.agent/skills/packageStandard/SKILL.md` |
| Multi-canister mesh | `.agent/skills/falconUniverseStandard/SKILL.md` |
| ORM / 3NF models | `.agent/skills/ormStandard/SKILL.md` |
| Performance & caching | `.agent/skills/performanceStandard/SKILL.md` |
| Code style | `.agent/skills/codingStandard/SKILL.md` |
| Errors | `.agent/skills/errorHandlingStandard/SKILL.md` |
| Migrations | `.agent/skills/migrationStandard/SKILL.md` |
| Tests | `.agent/skills/testingStandard/SKILL.md` |
| Endpoints | `.agent/skills/endpointsStandard/SKILL.md` |
| Write Motoko | `.agent/skills/motokoStandard/writingMotokoStandard/SKILL.md` |
| Project setup | `.agent/skills/guideStandard/projectSetupStandard/SKILL.md` |
| Local deploy | `.agent/skills/guideStandard/localDeployStandard/SKILL.md` |
| Production deploy | `.agent/skills/guideStandard/productionDeployStandard/SKILL.md` |
| Canister deploy & cycles triage | `.agent/skills/deployStandard/SKILL.md` |
| Stable memory & 400 GiB storage | `.agent/skills/stableStorageStandard/SKILL.md` |
| Security & pre-deploy gate | `falcon audit:security` (`falcon a:s --fix`) |
| Safety guardrails & restrictions | `.agent/skills/restrictionStandard/SKILL.md` |
| ICPay controllers | `.agent/skills/icpayControllerStandard/SKILL.md` |
| Custom domains / SSL | `.agent/skills/domainStandard/SKILL.md` |
| Cycle costs & pricing | `.agent/skills/cycleCostStandard/SKILL.md` |
| Release | `.agent/skills/guideStandard/releaseStandard/SKILL.md` |
| Deploy reference | `.agent/skills/motokoStandard/deployGuideStandard/SKILL.md` |
| Frontend | `.agent/skills/frontendStandard/SKILL.md` |
| @icp-sdk | `.agent/skills/icpsdkStandard/SKILL.md` |
| Versions & dependencies | `.agent/skills/versionStandard/SKILL.md` |
| **ICP Protocol & Architecture** | `backend/.agent/skills/internetComputer/SKILL.md` |
| **Backend Local Index** | `backend/.agent/SKILLS.md` |
| **Wallet demo (Phase 3)** | `/wallet` — [`docs/phase/3/PLAN.md`](docs/phase/3/PLAN.md) |
| Logo / brand | `.agent/skills/logoStandard/SKILL.md` |
| II auth | `.agent/skills/motokoStandard/internetIdentityAuthStandard/SKILL.md` |
| RBAC / auth | `.agent/skills/motokoStandard/authorizationStandard/SKILL.md` |
| HTTP outcalls | `.agent/skills/motokoStandard/httpOutcallsStandard/SKILL.md` |
| Threshold signatures (Solana/Bitcoin/EVM) | `.agent/skills/motokoStandard/thresholdSignaturesStandard/SKILL.md` |
| EVM RPC (Ethereum/Base/Arbitrum) | `.agent/skills/extensionsStandard/evmRpcStandard/SKILL.md` |
| vetKeys (on-chain encryption) | `.agent/skills/extensionsStandard/vetKeysStandard/SKILL.md` |
| Extensions (OpenAI, Stripe, email, …) | [`.agent/SKILLS.md`](.agent/SKILLS.md) → Extensions |
| Connectors (Slack, Gmail, Calendar) | [`.agent/SKILLS.md`](.agent/SKILLS.md) → Connectors |

### Finance standards (`financeStandard/`)

Hub money layer for Phase 1. **Hazards only** (fees, double-credit, address formats): [`motokoStandard/ledgerIntegrationStandard`](.agent/skills/motokoStandard/ledgerIntegrationStandard/SKILL.md). **Composition patterns** below.

| What | When to use | Skill | Hub packages |
|---|---|---|---|
| **Wallet** — derive accounts, deposit addresses, balance reads | New wallet feature, deposit UI, multi-token (ICP / ckBTC) | [`walletStandard`](.agent/skills/financeStandard/walletStandard/SKILL.md) | `subaccount`, `ledger`, `icrc1`, `wallet` |
| **Transfer** — send ICRC, fee reserve, idempotency | `TransferService.send`, user-to-user sends | [`transferStandard`](.agent/skills/financeStandard/transferStandard/SKILL.md) | `transfer`, `transaction`, `icrc1` |
| **Transaction** — history index, deposit sync | `TxStore`, history API, reconciliation | [`transactionStandard`](.agent/skills/financeStandard/transactionStandard/SKILL.md) | `transaction` |
| **Swap** — AMM liquidity, slippage, ICRC-2 trade | `SwapService.swap`, multi-token swaps, KongSwap/ICPSwap | [`swapStandard`](.agent/skills/financeStandard/swapStandard/SKILL.md) | `icrc1`, `icrc2`, `swap`, `transaction` |

**Architecture rules (all finance skills):**

- Hub pkgs = pure logic; only `services/` awaits the ledger
- `amount + fee <= balance` before transfer
- Two tx rows per internal transfer
- `subaccount.fromPrincipal` only — never hand-roll
- Layering: `api → services → repositories → storage`

```bash
falcon add pkg wallet      # pulls subaccount, ledger, icrc1, wallet
falcon add pkg transfer
falcon add pkg transaction
```

Reference implementation (Phase 3): [docs/phase/3/PLAN.md](docs/phase/3/PLAN.md)

### Skill folders (camelCase, `*Standard` suffix)

```
.agent/skills/
├── commandStandard/
├── codingStandard/
├── errorHandlingStandard/
├── integrationStandard/
├── layeringStandard/
├── migrationStandard/
├── testingStandard/
├── endpointsStandard/
├── frontendStandard/
├── logoStandard/
├── icpayControllerStandard/
├── domainStandard/
├── icpsdkStandard/
├── falconUniverseStandard/
├── ormStandard/
├── cycleCostStandard/
├── versionStandard/
├── stableStorageStandard/
├── restrictionStandard/
├── deployStandard/
├── extensionsStandard/
│   ├── openAiStandard/
│   ├── objectStorageStandard/
│   ├── stripeStandard/
│   ├── emailStandard/
│   └── …
├── connectorsStandard/
│   ├── slackConnectorStandard/
│   ├── googleMailConnectorStandard/
│   └── googleCalendarConnectorStandard/
├── financeStandard/
│   ├── walletStandard/
│   ├── transferStandard/
│   ├── transactionStandard/
│   └── swapStandard/
├── guideStandard/
│   ├── projectSetupStandard/
│   ├── localDeployStandard/
│   ├── productionDeployStandard/
│   └── releaseStandard/
└── motokoStandard/
    ├── writingMotokoStandard/
    ├── testingMotokoStandard/
    ├── migratingMotokoStandard/
    ├── migrationTroubleshootingStandard/
    ├── httpOutcallsStandard/
    ├── authorizationStandard/
    ├── ledgerIntegrationStandard/
    ├── internetIdentityAuthStandard/
    ├── cyclesAndCostStandard/
    ├── buildAndTestStandard/
    └── deployGuideStandard/
```

## Docs

Read [`docs/guides/`](docs/guides/README.md) for full project and architecture documentation.

| Document | Contents |
|---|---|
| [docs/guides/README.md](docs/guides/README.md) | Documentation index & framework overview |
| [docs/guides/commands.md](docs/guides/commands.md) | Full `falcon` CLI reference & aliases |
| [docs/guides/architecture.md](docs/guides/architecture.md) | 4-tier Motoko architecture & persistent memory |
| [docs/guides/motoko.md](docs/guides/motoko.md) | Motoko 2.3.1 language powers, EOP memory model, and FalconORM guide |
| [docs/guides/universe.md](docs/guides/universe.md) | Falcon Universe multi-canister event mesh ("Kafka for Motoko") |
| [docs/guides/audit.md](docs/guides/audit.md) | Motoko code validator & linter (`falcon audit code:motoko`) |
| [docs/guides/packages.md](docs/guides/packages.md) | `icp-hub` packages (`falcon add pkg`), registry list |
| [docs/guides/finance.md](docs/guides/finance.md) | Money layer: ICPay, subaccounts, ICRC-1/2, custodial wallets |
| [docs/guides/frontend.md](docs/guides/frontend.md) | Next.js frontend with `@icp-sdk/core` & `@icp-sdk/auth` |
| [packages/falcon-cli/README.md](packages/falcon-cli/README.md) | Ops folder structure & tooling |
| [packages/falcon-cli/templates/feature/](packages/falcon-cli/templates/feature/) | `falcon m:f` scaffold templates |
| [packages/falcon-cli/templates/prompt/saas/](packages/falcon-cli/templates/prompt/saas/README.md) | 10 ready-made full-stack SaaS product prompts |

## Safety

- Upgrade only on mainnet
- Mainnet deploy requires TTY confirm
- Never commit `.env`, `*.pem`, `identity.json`
