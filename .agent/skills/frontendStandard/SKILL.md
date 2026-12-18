---
name: frontendStandard
description: >-
  IcFalcon Next.js frontend — shadcn/ui only, camelCase folders, services/hooks/lib
  layering, static export, Internet Identity. Read before any frontend change.
---

# IcFalcon — Frontend Standard

Next.js App Router, static export, shadcn preset `base-maia`. All UI through shadcn.
No raw Tailwind on feature UI except rare layout tweaks via `cn()` on shadcn components.

Local detail skills: [`frontend/.agent/SKILLS.md`](../../../frontend/.agent/SKILLS.md)

---

## Layout

```
frontend/
├── app/
│   ├── layout.tsx
│   ├── globals.css          theme tokens only — no feature styles
│   └── (app)/
│       └── page.tsx
├── components/
│   ├── ui/                  shadcn primitives only
│   ├── auth/
│   │   └── AuthProvider.tsx
│   └── <feature>/
│       └── <Feature>Panel.tsx
├── hooks/
│   └── <feature>/
│       └── use<Feature>.ts
├── lib/
│   ├── utils.ts             cn() — shadcn alias
│   └── <feature>/
│       └── <helper>.ts
├── services/
│   ├── client.ts            actor factory + call()
│   ├── idl.ts               candid IDL
│   ├── icp.ts               host, canisterId, iiUrl
│   └── <feature>/
│       └── <feature>.ts
├── components.json
└── .agent/                  frontend-local skill index
```

---

## Naming

| Item | Rule | Example |
|---|---|---|
| Folders | camelCase | `feature`, `auth`, `ui` |
| Component files | PascalCase | `FeaturePanel.tsx` |
| Hook files | camelCase, `use` prefix | `useFeature.ts` |
| Service files | camelCase | `feature.ts` |
| Lib files | camelCase | `formatAmount.ts` |
| Exports | named only | no `export default` |

Max ~300 lines per file. Split by concern when larger.

---

## shadcn/ui only

Setup installs every component automatically:

```bash
falcon s:init
```

Runs `npx shadcn@latest add --all` via `packages/falcon-cli/scripts/setup/setup-frontend.sh`, then starts `npm run dev`.

Manual add:

```bash
cd frontend && npx shadcn@latest add button card input
```

| Need | Use |
|---|---|
| Button, input, form | `@/components/ui/*` |
| Page sections | shadcn blocks CLI first |
| Spacing tweak | `cn()` on shadcn component `className` |
| Icons | `lucide-react` (preset default) |

Forbidden on feature UI:

- Raw `<button>`, `<input>`, `<div className="flex gap-4 ...">` layouts that duplicate Card, Stack, or block patterns
- Custom CSS files for components
- Inline `style={{}}` except unavoidable browser APIs

Allowed Tailwind:

- `cn("w-full")` on shadcn `Button`, `Card`, etc.
- `className` on `html` / `body` in root layout
- Theme variables in `app/globals.css`

Full sections (auth, sidebar shell, dashboard): install a block, move feature parts to `components/<feature>/`, wire services — see [`frontend/.agent/skills/shadcnStandard/SKILL.md`](../../../frontend/.agent/skills/shadcnStandard/SKILL.md).

---

## Layer rules

```
app/page  →  components/<feature>  →  hooks/<feature>  →  services/<feature>
                                      ↘  lib/<feature>
```

| Layer | Path | Contains |
|---|---|---|
| `services/` | canister calls | `call()`, actor methods, `Outcome<T>` |
| `hooks/` | client data | SWR, `use*` + `"use client"` when needed |
| `lib/` | pure TS | format, parse, constants — no React, no actor |
| `components/ui/` | shadcn | generated primitives only |
| `components/<feature>/` | feature UI | composes ui + hooks |

Never create `HttpAgent` outside `services/client.ts`.
Never call the actor from a component — go through `services/<feature>/`.

---

## services/

Shared root:

- `client.ts` — `createActor`, `call`, `Outcome<T>`
- `idl.ts` — sync after `falcon b:test` when API changes
- `icp.ts` — `host`, `canisterId`, `iiUrl`

Per feature (`falcon m:f` scaffolds `services/<name>/<name>.ts`):

```typescript
import type { Identity } from "@icp-sdk/core/agent"
import { call } from "@/services/client"

export function createOrder(identity: Identity | undefined, name: string) {
  return call(identity, "Create failed", (actor) => actor.createOrder(name))
}
```

Named async functions only. Return `Outcome<T>` from `call()`.

---

## hooks/

One folder per feature. SWR for reads; mutations call services then `mutate`.

```typescript
import useSWR from "swr"
import { listFeatures } from "@/services/feature/feature"

export function useFeatures() {
  return useSWR("features", async () => {
    const result = await listFeatures()
    if (!result.ok) throw new Error(result.error)
    return result.data
  })
}
```

Import: `@/hooks/<feature>/use<Name>`

- **Hydration-safe `localStorage` SWR `fallbackData`**: Guard any `localStorage` reads used as SWR `fallbackData` with `useSyncExternalStore` (returning `undefined` on the server snapshot) to prevent SSR/client hydration mismatches on static-exported pages.

SWR reference: [`frontend/.agent/skills/swrOfficialStandard/SKILL.md`](../../../frontend/.agent/skills/swrOfficialStandard/SKILL.md)

---

## lib/

Pure helpers. Import: `@/lib/<feature>/<file>` or `@/lib/utils` for `cn`.

No React, no `@icp-sdk/*`, no SWR.

---

## components/

Feature components: `components/<feature>/<Name>.tsx`

```tsx
"use client"

import { Button } from "@/components/ui/button"
import { Card, CardContent, CardHeader, CardTitle } from "@/components/ui/card"
import { cn } from "@/lib/utils"

export function FeaturePanel({ className }: { className?: string }) {
  return (
    <Card className={cn(className)}>
      <CardHeader>
        <CardTitle>Feature</CardTitle>
      </CardHeader>
      <CardContent>
        <Button type="button">Save</Button>
      </CardContent>
    </Card>
  )
}
```

Default to Server Components. `"use client"` on the smallest leaf that needs state or events.

---

## app/

Static export (`output: "export"`). Route groups: `app/(app)/`, `app/(auth)/`.

- **Never enable `experimental.inlineCss: true`** in `next.config.ts`: Prevents ~679 KB/page CSS duplication across static `.html`/`.txt` files, keeping `frontend/out/` compact (~114 MB vs ~489 MB) and avoiding `IC0207` out-of-cycles errors on asset canisters.
- **Use query params (`?id=...`), never dynamic `[slug]` or runtime `/api/*` routes**: Ensures full compatibility with `ICP_STATIC_EXPORT=1` (`output: "export"`), where `app/api/` is stashed and there is no Node.js runtime.

Pages compose feature components — no business logic in `page.tsx`.

Env: `frontend/.env.example` — `NEXT_PUBLIC_CANISTER_ID_APP`, `NEXT_PUBLIC_DFX_NETWORK`, `NEXT_PUBLIC_HOST`, `NEXT_PUBLIC_II_URL`.

---

## Static-Site Headers, Caching & Routing (`_headers` / `_redirects`)

ICP Asset Canisters automatically provide `ETag` (`304 Not Modified`), gzip/Brotli compression, and cryptographic response certification, **but apply no default `Cache-Control` or security headers**:

- **`frontend/public/_headers`** (copied into `frontend/out/_headers`):
  - Patterns match **files, not URLs** (use `/index.html`, `/*.html`, `/_next/static/*`, `/assets/*`).
  - Matching blocks combine; `Content-Type:` overrides stored media types.
  - **Never** include reserved headers (rejected at deploy): `Content-Length`, `Content-Encoding`, `ETag`, `Transfer-Encoding`, `Accept-Ranges`, `Content-Range`, `IC-Certificate`, `IC-CertificateExpression`, `Location`.
- **`frontend/public/_redirects`**:
  - Include `/*  /index.html  200` for SPA fallback routing and always use leading-slash absolute paths (`/assets/...`, `/_next/...`) so nested routes never 404.
- **Perceived Latency**: Render last-viewed canister responses from `IndexedDB` / SWR cache first, then refresh from canister `query` calls (~100–167 ms) in the background.
- **`sync` vs. `deploy`**: Use **`falcon f:build && falcon c:sync`** (`icp sync <frontend> -e ic`) when only static assets, `_headers`, `_redirects`, or `.well-known/ic-domains` changed (fast upload, no Wasm reinstall). Use **`icp deploy`** / **`falcon b:deploy`** when canister Wasm code changed.

---

## Code style

- No comments in source files
- Self-explanatory names over annotations
- No commented-out code
- No `fetch()` in components
- No duplicate shadcn primitives — use `components/ui/`

---

## New feature checklist

1. `falcon m:f <Name>` — backend + service + panel scaffold
2. Update `services/idl.ts` if actor API changed
3. Add shadcn components: `npx shadcn@latest add …`
4. Replace scaffold panel raw HTML with shadcn `Card`, `Button`, `Input`
5. Optional `hooks/<name>/use<Name>.ts` for SWR
6. Optional `lib/<name>/` for pure formatters
7. `falcon f:build` — must pass

---

## Related

| Topic | Path |
|---|---|
| Frontend local index | [`frontend/.agent/SKILLS.md`](../../../frontend/.agent/SKILLS.md) |
| lib detail | [`frontend/.agent/skills/libStandard/SKILL.md`](../../../frontend/.agent/skills/libStandard/SKILL.md) |
| hooks detail | [`frontend/.agent/skills/hooksStandard/SKILL.md`](../../../frontend/.agent/skills/hooksStandard/SKILL.md) |
| shadcn components | [`frontend/.agent/skills/shadcnStandard/SKILL.md`](../../../frontend/.agent/skills/shadcnStandard/SKILL.md) |
| package versions | [`frontend/.agent/skills/versionStandard/SKILL.md`](../../../frontend/.agent/skills/versionStandard/SKILL.md) |
| Full feature flow | [`../integrationStandard/SKILL.md`](../integrationStandard/SKILL.md) |
| II auth | [`../motokoStandard/internetIdentityAuthStandard/SKILL.md`](../motokoStandard/internetIdentityAuthStandard/SKILL.md) |
| Deploy / env | [`../motokoStandard/deployGuideStandard/frontend-connection.md`](../motokoStandard/deployGuideStandard/frontend-connection.md) |
| Production deploy | [`../guideStandard/productionDeployStandard/SKILL.md`](../guideStandard/productionDeployStandard/SKILL.md) |
