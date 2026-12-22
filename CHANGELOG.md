# Changelog

All notable changes to IcFalcon are documented here.

## [0.3.13] - 2026-12-22

### Added
- **IC Limits, HTTP & Entity-Error Standards**: Extended `backend/pkg/errors/result.mo` (`entityErr`, `rateLimited`, `413`/`422`/`503`/`504`), `backend/pkg/rate-limit/limit.mo` (`check()` with `retryAfterSec`), `backend/pkg/http/http.mo` (`MAX_INGRESS_BYTES`, `MAX_REPLY_BYTES`, `clampLimit`, `HttpRequest`/`HttpResponse`, `tooManyRequestsResponse`), and added `frontend/lib/ic/dashboardApi.ts` (`30s` timeout, `429 Retry-After` jitter backoff, `"ok" | "empty" | "error"` states).
- **AI-Agent `moc 2.3.1` & `mops 3.8.0` Upgrade**: Upgraded toolchain to `moc 2.3.1` with `--ai-errors` in `backend/mops.toml` (`[canisters.app]`, `[moc] args = ["--ai-errors"]`) and `validate-code.sh`; enforced `mops install --locked` + `mops verify` in CI.
- **Upgraded 4-Stage Security Gate (`falcon a:s`)**: Enforced `Blob.size(arg)` / `msg_arg_data().len()` ingress payload cap, `backend/icp.yaml` fallback, `--default-persistent-actors` removal check, Rust `--workspace` test support, and bounded `list*` query verification.
- **AI Documentation Sync**: Updated `AGENTS.md` (Framework Powers & Limits), `README.md`, `commandStandard`, `versionStandard`, `errorHandlingStandard`, `httpOutcallsStandard`, and `ic-dashboard-api.md`.

### Fixed
- **Latent `backend/pkg/` Typos**: Fixed `Tex` -> `Text` in `backend/pkg/audit-log/audit-log.mo`, `In` -> `Int` in `backend/pkg/lock/lock.mo`, and removed unused `Array` imports in `backend/pkg/orm/index.mo` and `table.mo`.

## [0.3.12] - 2026-12-21

### Changed
- **`mo:core` Upgrade (`2.7.2`)**: Upgraded `backend/mops.toml`, `backend/mops.lock`, `packages/falcon-cli/scripts/setup/framework-update.sh`, and `versionStandard` to `core@2.7.2` (fixing `List.fill` / reverse-iteration guards and `pure/Map.take` / `pure/Set` improvements), and added the complete `mo:core@2.7.2` module map to `codingStandard`.

## [0.3.11] - 2026-12-18

### Improved
- **`create-icfalcon` `icp` / `dfx` Check**: Updated `checkPrerequisites()` in `packages/create-icfalcon/bin/create-icfalcon.js` to accept `icp` (`icp-cli`) or `dfx` instead of requiring legacy `dfx` alone.
- **CI Fresh-Clone Smoke Test**: Added `fresh-clone-smoke` job to `.github/workflows/ci.yml` (`mops install && mops test` on a clean checkout) to catch untracked files or toolchain mismatches before release.

## [0.3.10] - 2026-12-18

### Fixed
- **`setup-init.sh` Motoko Toolchain Pin**: Updated `mops toolchain use moc 1.6.0` to `moc 2.2.7` so fresh `create-icfalcon` projects do not downgrade `backend/mops.toml` and hit `M0219`/`M0220` errors.
- **Tracked `Orm.test.mo`**: Added `backend/testing/pkg/Orm.test.mo` to git so `TestRunner.mo` compiles cleanly on fresh clones.
- **Local Internet Identity Routing**: Updated `frontend/services/auth/auth.ts` (`getAuthHost`) to route `AuthClient`'s II agent to `https://icp-api.io` when `NEXT_PUBLIC_II_URL` points to mainnet Internet Identity (`identity.ic0.app` / `id.ai`), eliminating `IC0301: Canister rdmx6-jaaaa-aaaaa-aaadq-cai not found` on local dev.

## [0.3.9] - 2026-12-18

### Changed
- **Release `0.3.9`**: Published latest `icfalcon` and `create-icfalcon` packages with `AGENTS.md`, `commandStandard`, modular pre-deploy security gate, `icp-cli` alignment, and port `8000` / `--production` CLI fixes.

## [0.3.8] - 2026-12-18

### Added
- **Modular Pre-Deploy Security & Quality Gate (`falcon a:s` / `falcon a:s --fix`)**: Added 4-stage security & quality checks (`01_universal.sh`, `02_motoko.sh`, `03_rust.sh`, `04_frontend.sh`) enforcing `inspect_message` ingress guards, no leaked secrets/PEMs, `mops verify`, orthogonal persistence, `--max-stable-pages 6553600` (400 GiB), `wasm_memory_limit: 1gib`, `_headers` / `_redirects` asset rules, and mainnet cycles runway checks.
- **`stableStorageStandard` Skill**: Added `.agent/skills/stableStorageStandard/SKILL.md` for on-chain 400 GiB `mo:core/Region` storage, 1 MiB chunking, and upgrade safety.
- **`icp-cli` Alignment**: Added `falcon canister:sync` (`falcon c:sync`), `falcon cycles:fund` (`falcon y:fund`), and aligned `canister-deploy.sh`, `canister-call.sh`, `canister-manage.sh`, and `cycles-op.sh` with `icp-cli` (`1.8+`).

### Fixed
- **CLI Spawn & Flags**: Fixed `packages/falcon-cli/bin/falcon.js` root/binary resolution, stripped `--production` / `--prod` / `--ic` / `--local` before forwarding args to `icp deploy`, and freed stale port `8000` / `icp-cli-network-launcher` processes before starting the local replica.
- **Docs & Standards**: Synced `AGENTS.md` and `commandStandard` with `packages/falcon-cli/`, `create-icfalcon`, and all `falcon.yaml` commands.

## [0.3.7] - 2026-12-05

### Added
- **`performanceStandard` Skill**: Added comprehensive backend performance, caching, latency optimization, and benchmarking guide (`.agent/skills/performanceStandard/SKILL.md`), wired into `.agent/SKILLS.md` and `AGENTS.md`.
- **Static Export & Asset Canister Guardrails**: Added `experimental.inlineCss: false`, query-param routing (`?id=...`), `useSyncExternalStore` SWR hydration, and safe frontend-only `--mode reinstall` rules to `frontendStandard` and `deployStandard`.
- **Full Skill Sync in `falcon update`**: Updated `ops/scripts/framework-update.sh` to automatically sync `backend/.agent/` and `frontend/.agent/` alongside `.agent/`.

### Performance
- **FalconORM Group Indices (`mo:core/Set`)**: Upgraded `groupIndices` in `backend/pkg/orm/` from `[Text]` arrays to `Set.Set<Text>`, eliminating $O(N^2)$ array copies on hot foreign-key inserts/updates/deletes.
- **$O(1)$ Doubly-Linked `LruCache`**: Replaced $O(N)$ timestamp-scan eviction in `backend/pkg/lru-cache/lru-cache.mo` with an intrusive doubly-linked list + `Map` for $O(1)$ eviction/promotion and deterministic LRU accuracy.
- **TTL `Cache` Cleanup**: Added lazy expired-key deletion in `Cache.get`, plus `delete`, `size`, and `prune` helpers in `backend/pkg/cache/cache.mo`.

## [0.3.6] - 2026-12-04

### Changed
- **Official Repository Transfer (`icpaylabs/icfalcon`)**: Updated repository ownership, npm metadata (`repository`, `bugs`), `create-icfalcon` clone URL, `falcon update` bundle source, and documentation links to `https://github.com/icpaylabs/icfalcon`.

## [0.3.5] - 2026-12-04

### Added
- **Motoko 2.2.7 & `mo:core@2.7.1` Upgrade**: Upgraded Motoko compiler from `1.6.0` to `2.2.7` and `mo:core` from `2.6.1` to `2.7.1` (including `Records`, `Variants`, and `Unit` modules).
- **Modernized Motoko 2.x Codebase**: Migrated all 137 `.mo` files to native `actor` syntax (removing redundant `persistent` keyword), UFCS dot notation (`id.toText()`, `store.remove()`), and `.values()` iteration.
- **Next.js 16.5.0 & TypeScript 7.0.2 Frontend Stack**: Upgraded `next` (`16.5.0` Turbopack), `typescript` (`7.0.2`), `@icp-sdk/auth` (`11.3.0`), `@icp-sdk/core` (`6.1.4`), `lucide-react`, `shadcn`, `recharts`, and `react-resizable-panels` with 0 vulnerabilities.
- **FalconORM Power Upgrade (`backend/pkg/orm/`)**:
  - Replaced $O(N^2)$ insertion sort with $O(N \log N)$ `Array.sort` and added `orderByCmp`.
  - Replaced manual slicing/dedup with `Array.sliceToArray` and `mo:core/Set`.
  - Added `queryByIndex` for $O(\log N)$ indexed fluent queries.
  - Added aggregations & analytics (`sum`, `minBy`, `maxBy`, `groupBy`, `distinctBy`, `pluck`, `map`, `any`, `allMatch`, `last`, `exists`, `isEmpty`).
  - Added bulk table operations (`findManyByIds`, `countWhere`, `updateMany`, `deleteWhere`, `clear`) with full unit test coverage in `Orm.test.mo`.

### Fixed
- **`backend/pkg/orm/relation.mo`**: Fixed `Tex` type typo to `Text`.
- **BSD `grep`/`sed` Linter Bug**: Fixed `[ \t]+$` regex in `ops/scripts/code/motoko/validate-code.sh` to `[[:blank:]]+$` and added `.vals()` and redundant `persistent actor` checks.
- **Skills & Updater Sync**: Updated `versionStandard`, `codingStandard`, `ormStandard`, `main.mo.tpl`, and `framework-update.sh` to `moc 2.2.7` and `core 2.7.1`.

## [0.3.4] - 2026-11-23

### Added
- **Production `@icp-sdk/auth` Standard (ICPay Pattern)**: Fully integrated the battle-tested ICPay authentication architecture into `.agent/skills/icpsdkStandard/` and `frontend/services/auth/auth.ts`.
- **Multi-Provider & Federated Web3 Login**: Support for Internet Identity, Passkeys (FaceID, TouchID, YubiKey), and OpenID providers (`Google`, `Apple`, `Microsoft`) via `OpenIdProvider`.
- **Dual-Transport Architecture**: Desktop Popup (`window`) and Mobile Redirect (`redirect`) transports with automatic state resumption via `resumeRedirectSignIn()`.
- **Self-Healing Session Binding**: Probes backend canister on load (`openBackendSession`), auto-purging invalid, expired, or wrong-network delegations (`discardRejectedSession`).
- **Dedicated `/login` Auth Route**: Implemented `frontend/app/(auth)/login/page.tsx` featuring IcFalcon branding, Passkeys, federated OpenID grid, and mobile redirect fallback.
- **Enhanced Framework Updater**: Upgraded `falcon update` (`falcon up`) with automatic GitHub bundle extraction for standalone and private user projects, protecting `backend/src/` and user state.

### Fixed
- **`identityProvider` Object Signature**: Standardized `{ authorizeUrl, canisterId }` object signature across `frontend/services/auth/auth.ts`, `ops/docs/frontend.md`, and `versionStandard`, eliminating runtime `TypeError`.
- **Audio Feedback**: Added zero-asset Web Audio API login chime in `frontend/lib/ui/successChime.ts`.

## [0.3.3] - 2026-11-23

### Added
- **AI-Guaranteed `mo:core` Standard Rules**: Documented authoritative `mo:core` (2.x) API lookup table in `.agent/skills/codingStandard/SKILL.md` (methods for strings, arrays, iterators, and converters).
- **Automated AI Linter Checks**: Enhanced `falcon audit code:motoko` (`validate-code.sh`) to automatically detect and flag deprecated/removed `mo:base` methods (`Array.append`, `Array.subArray`, `Text.toLowercase`, `Text.toUppercase`, `Text.substring`, `Array.fromIter`, and `#debug` keyword collisions).
- **Language Guardrail Documentation**: Formulated explicit AI warning sections for Motoko reserved words (`#debug`, `func object`), `var` record mutability (`M0179`), and async return shareability (`M0033`).
- **Cleaned Package Whitespace**: Auto-fixed all trailing whitespace across all 137 Motoko backend files.

## [0.3.2] - 2026-11-23

### Fixed
- **`mo:core@2.6.1` Package Alignment**: Conducted comprehensive audit of all packages under `backend/pkg/` against `backend/.mops/core@2.6.1/src/`.
- **String & Text Operations**: Migrated `Text.toLowercase` and `Text.toUppercase` to `Text.toLower` and `Text.toUpper`; replaced non-existent `Text.substring` with idiomatic `Iter.take` and char iterators (`slug`, `string`).
- **Array Operations**: Replaced deprecated `Array.append` with `Array.concat<T>` across `array`, `blob`, `indexer`, `multisig`, and `upload`.
- **Iterator & VarArray Modernization**: Migrated `Array.fromIter` to `Iter.toArray` in `orm/index` and `Array.fromVarArray` to `VarArray.toArray` in `orm/query`.
- **Record Construction & Mutability**: Fixed `var` field initialization in `job-queue` and `dead-letter-queue`; aligned functional record updates in `dao`, `escrow`, and `upload`.
- **Reserved Keywords**: Renamed keyword-colliding function `object` to `obj` in `json` and keyword variant `#debug` to `#dbg` in `logger`.
- **Async Function Typing**: Specialized generic async boundaries in `retry` and `saga` to concrete shared types satisfying Motoko's `shared` return constraint.
- **Compiler Cleanliness**: Eliminated all unused imports and variables across backend packages.

## [0.3.1] - 2026-11-23

### Changed
- **Official Website & Homepage**: Set official homepage to `https://icpay.cloud/icfalcon` across GitHub repository metadata, npm packages (`icfalcon`, `create-icfalcon`), and Next.js frontend navigation.
- **GitHub Repository Topics**: Configured official topics and tags (`canister`, `cli`, `framework`, `icfalcon`, `icp`, `icpay`, `internet-computer`, `motoko`, `nextjs`, `typescript`, `web3`) on `prasangaramanpokharel/icfalcon`.
- **Frontend Navigation & Links**: Updated top navigation and hero action buttons to direct to `https://icpay.cloud/icfalcon` and official documentation.

## [0.3.0] - 2026-11-23

### Added
- **Native `icp-cli` Toolchain**: Migrated build, network, and deployment pipelines from legacy `dfx` to native `icp-cli` (`v1.8.0`) with `icp.yaml` and PocketIC test networks.
- **Zero-Failure Local Auto-Deploy (`falcon b:deploy --local`)**: Automatically detects local test network status, kills stale processes, starts background network on port 8000, and deploys without manual intervention.
- **Full-Stack Env Synchronization**: Local backend deployments automatically update `frontend/.env.local` with the active canister ID and host (`http://127.0.0.1:8000`).
- **Interactive Cycles Funding (`falcon y:fund` / `falcon cycles:fund`)**: Minimal, formal terminal prompt displaying required ICP, Account ID, Principal, and a high-contrast UTF-8 QR code for scanning from mobile wallets (Plug, Bitfinity, Oisy, NNS), with interactive auto-deploy on confirmation (`I have sent [y/N]`).
- **Multi-Token Swap Standard (`swapStandard`)**: Formal protocol for multi-token AMM trading (ICP, ckBTC, ckETH, ckUSDC, ICRC tokens) with pre-flight liquidity depth checks, slippage bounds, comprehensive three-part fee breakdown, and ICRC-2 delegation flows.
- **AI Safety Guardrails (`restrictionStandard`)**: Strict rules prohibiting autonomous execution of destructive commands (`canister:delete`, `--mode=reinstall`, wasm state wipes, identity deletion) without explicit bold user confirmation (`CONFIRM EXECUTE`).
- **Authoritative Full-Stack Deploy Standard (`deployStandard`)**: Comprehensive root standard detailing end-to-end deployment runbooks for backend Motoko and Next.js frontend across local and mainnet environments.

### Fixed
- **Clean Artifacts & Legacy Removal**: Deleted obsolete `backend/.dfx/` and empty root `testing/` directories.
- **Deprecation Warnings**: Resolved all `dfx is deprecated` warnings by routing canister operations (`c:status`, `c:ping`, `c:id`) through native `icp-cli`.

## [0.2.5] - 2026-09-28

### Fixed

- **Global CLI Working Directory Context**: `falcon` now intelligently walks up from `$PWD` to discover the enclosing project's `falcon.yaml` instead of resolving to the installation symlink directory, ensuring commands (`falcon add pkg`, `falcon b:deploy`, etc.) execute on the user's active project
- **Self-Healing Package Reinstall**: `falcon add pkg` checks disk directory state and re-downloads missing package files into `backend/pkg/<name>` even if an entry existed in `icp.pkg`
- **Fallback CLI Scripts**: Automatic fallback from local project `ops/` to `CLI_ROOT/ops/` when executing global falcon commands across projects

## [0.2.4] - 2026-09-28

### Added

- **Ultra-Premium Landing Page**: Redesigned landing page with luminous background meteors, animated ShineBorder backend status card, and icPay partner attribution
- **Interactive Theme Switch**: Instant reactive dark/light mode toggle in the header with persistent localStorage caching and zero SSR hydration flicker
- **Documentation & Commands CTAs**: Prominent quick links for Framework Documentation and CLI Commands Reference

## [0.2.3] - 2026-09-28

### Added

- **Frontend Production Preview (`falcon f:production` / `falcon f:prod`)**: Command to serve the static production bundle using `npx serve@latest out` inside `frontend/`
- **Package Standard Skill (`packageStandard`)**: AI skill for discovering, mapping, and enforcing icp-hub package adoption
- **Hub Registry Expansion**: 21 enterprise packages registered in `hub/index.json` (117 total) and synced to GitHub `master` and `main`
- **10 Ready-Made SaaS Product Prompts**: Copy-pasteable AI prompts under `ops/templates/prompt/saas/` with full specifications

## [0.2.2] - 2026-09-27

### Fixed

- **Self-healing Local Replica**: Auto-cleanup for orphaned `pocket-ic`, lingering `dfx start`, `icx-proxy`, and stale `.dfx/network/local/pid` process locks (`kill_lingering_replica_processes`)
- **Clean Replica Deployment**: Cleared hardcoded local canister IDs from `canister_ids.json` and added automatic fallback from upgrade to install mode on clean replica subnet initialization
- **Non-blocking Scaffolding**: `npm create icfalcon@latest` returns cleanly to shell prompt with quickstart commands instead of blocking inside `npm run dev` (`FALCON_NO_DEV=1`)
- **Fast Frontend Setup**: Skips redundant shadcn network re-download in `setup-frontend.sh` when components already exist in `frontend/components/ui/`
- **Canister Call Working Directory**: `canister-call.sh` (`falcon c:call` and `falcon c:ping`) automatically targets `backend/` to resolve `dfx.json` from root
- **Git Ignore**: Added `test/`, `test-*/`, and `my-app/` scaffold test folders to `.gitignore`

### Added

- Comprehensive documentation suite under `ops/docs/` (`commands.md`, `architecture.md`, `universe.md`, `audit.md`, `packages.md`, `finance.md`, `frontend.md`)

## [0.2.1] - 2026-09-26

### Added

- Motoko Code Validator & Linter (`ops/scripts/code/motoko/validate-code.sh` and `ops/scripts/motoko-validator.sh`)
- `falcon audit code:motoko` and `falcon a:c:m` commands with auto-formatting (`--fix`) for trailing whitespace, CRLF, and EOF newlines
- Motoko code auditing integrated into production pre-flight checks (`falcon p:check`)
- `falconUniverseStandard` skill (`.agent/skills/falconUniverseStandard/SKILL.md`) for event-driven multi-canister architecture ("Kafka for Motoko")
- `pkg/universe` package with transactional outbox, idempotent inbox sliding-window deduplication, and wildcard topic broker
- High-throughput `mo:core/Queue` doubly-linked list backing for event outbox queue
- Timer heartbeat integration (`Timer.setTimer` & `Timer.recurringTimer`) for automatic event flushing
- Published `universe` package to the `icp-hub` registry

## [0.2.0] - 2026-09-24

### Added

- `icpsdkStandard` skill (`.agent/skills/icpsdkStandard/SKILL.md`) covering complete `@icp-sdk/core`, `@icp-sdk/auth`, and `@icp-sdk/signer` ecosystem
- `icpayControllerStandard` skill (`.agent/skills/icpayControllerStandard/SKILL.md`) for managing canister controllers via ICPay (icpay.app)
- Automated `mops` toolchain `moc` resolution in `ops/falcon` and `backend/scripts/run-tests.sh`
- Support for `--wasm-memory-persistence keep` on upgrade deploys for Motoko enhanced orthogonal persistence
- Official framework homepage linked at https://icpay.app/icfalcon

### Changed

- Migrated frontend from deprecated `@dfinity/*` packages to modern `@icp-sdk/core` and `@icp-sdk/auth`
- Streamlined `frontend/package.json` dependencies
- Set `--network ic` as default network target in `falcon` CLI (use `--local` for local replica)

## [0.1.0] - 2026-08-19

### Added

- Motoko backend with layered architecture (`api` → `service` → `repository` → `storage`)
- Next.js frontend with shadcn/ui (`base-maia` preset), dark theme, welcome page
- Global `falcon` CLI (`ops/falcon` + `falcon.yaml`) with scaffold, build, deploy, hub packages
- `falcon m:f <Name>` — Laravel-style module scaffolding
- icp-hub integration (`falcon add pkg`, `falcon p:list`, lock file `backend/icp.pkg`)
- Documentation under `docs/` (gettingStarted, backend, frontend, ops, packages, agents)
- AI agent skills under `.agent/skills/` (integration, frontend, Motoko, deploy)
- Internet Identity auth wiring on frontend
- 62 local `backend/pkg/` modules + hub registry support

### Changed

- Rebranded from icFrame to IcFalcon
- Renamed CLI from `icp` to `falcon`, config `falcon.yaml`
- `falcon s:init` installs frontend deps, all shadcn components, and runs static build

### Security

- Expanded `.gitignore` — excludes `node_modules`, `.mops`, `.dfx`, secrets, build output
- Removed vendored `backend/.mops` from version control
