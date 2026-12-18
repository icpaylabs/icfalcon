---
name: stableStorageStandard
description: "On-chain Stable Memory storage rules for IcFalcon — enforce mo:core/Region over 32-bit Wasm memory, --max-stable-pages 6553600 (400 GiB), 1 MiB chunked uploads, control/data plane isolation, and zero-downtime upgrade safety."
---

# Stable Storage Standard (`stableStorageStandard`)

All on-chain media, blobs, and large growing payloads in IcFalcon canisters must live in **IC Stable Memory** (up to `400–500 GiB` per canister), keeping 32-bit **Wasm Memory** (`4 GiB` hard ceiling) flat and reserved for compact index pointers.

> **On-chain vs. Off-chain:** Use this standard for **100% on-chain** media/blobs stored inside ICP canisters (`mo:core/Region`). For off-chain gateway storage (`ExternalBlob`), see [`objectStorageStandard`](../extensionsStandard/objectStorageStandard/SKILL.md).

---

## 1. Mandatory Storage Primitives (`mo:core/Region`)

- Store raw `Blob` bytes in **`mo:core/Region`** (`Region.new()`, `Region.grow()`, `Region.storeBlob()`, `Region.loadBlob()`).
- Keep only compact metadata pointers (`{ offset : Nat64; size : Nat }`) in Wasm `Map`.
- Configure `backend/canister.yaml` with `--max-stable-pages 6553600` (`6,553,600 × 64 KiB = 400 GiB`) so `Region.grow()` is not capped at the default `4 GiB` (`65536` pages) soft limit.
- Commit upload chunks contiguously so HTTP and slice reads execute as a single $O(1)$ `Region.loadBlob()` call.

```motoko
import Region "mo:core/Region";
import Map "mo:core/Map";
import Nat64 "mo:core/Nat64";

type BlobPointer = {
  offset : Nat64;
  size : Nat;
};
```

---

## 2. Control Plane vs. Data Plane Isolation

- **App / Control Plane canister:** Custody, auth, billing, permissions, and small metadata pointers only — store **0 raw media bytes** in `Map` or Wasm heap.
- **Data Plane / Storage shard canister:** Holds raw payload bytes in `mo:core/Region` up to `400_000_000_000` bytes (`400 GB`).
- **Sharding trigger:** When a storage shard approaches `250–300 GB`, deploy a new shard canister for new uploads while existing shards continue serving live reads.

---

## 3. Upload & Chunking Rules (Low Cycle Burn & Zero Heap Spikes)

- **Chunk size alignment:** Keep direct browser upload chunks at `1 MiB` (`1_048_576` bytes) and Xnet slices at `<= 1.5 MB` (`1_500_000` bytes), safely below the `2 MiB` IC ingress/Xnet cap.
- **Fail fast on rejection:** Abort immediately if a chunk upload fails and call `cancelUpload` to release temporary staging state so retries never spike Wasm heap pages.
- **Session cleanup:** Prune expired upload sessions using `mo:core/List` (avoid `Array.concat` in loops).
- **Private media confidentiality:** Gate `http_request` (`403 Forbidden`) and raw query reads for private blobs before slicing from `Region`.

---

## 4. Upgrade Safety & Verification

1. Preserve all existing persistent field names/types and keep read fallbacks across upgrades so live files remain readable with zero migration or reinstall.
2. Verify build and local upgrade:
   ```bash
   falcon a:c:m
   falcon b:test --local
   icp deploy -e local
   ```
3. Confirm post-upgrade via `falcon c:status --local` (or `icp canister status`) that Wasm `Memory size` remains flat while Stable Memory grows with new media uploads.

---

## Related

| Topic | Path |
|---|---|
| Object storage (off-chain `ExternalBlob`) | [`objectStorageStandard`](../extensionsStandard/objectStorageStandard/SKILL.md) |
| Performance & `Region` caching | [`performanceStandard`](../performanceStandard/SKILL.md) |
| Migrations | [`migrationStandard`](../migrationStandard/SKILL.md) |
| Coding standard (`mo:core`) | [`codingStandard`](../codingStandard/SKILL.md) |
