---
name: performanceStandard
description: >-
  Backend performance, caching, latency optimization, and benchmarking standard for IcFalcon.
  Covers FalconORM indexed queries, O(1) LruCache, TTL Cache, BloomFilter, RingBuffer,
  PriorityQueue, Mops memory-region packages, and Motoko unit testing / latency benchmarks.
---

# Performance Standard (`performanceStandard`)

Guide for keeping IcFalcon canisters fast, cycle-efficient, and free of $O(N^2)$ latency traps and GC pauses.

## Purpose

On the Internet Computer, every instruction costs cycles and hits per-message instruction limits. Linear scans, repeated array copies (`Array.concat` in loops), and unindexed queries degrade exponentially as data grows. This standard defines which IcFalcon and Mops packages to use, where to apply them, and how to benchmark and unit-test performance.

## When to use

- Designing or optimizing backend caching (`LruCache`, `Cache`)
- Writing high-volume queries or secondary-index lookups in FalconORM
- Avoiding $O(N^2)$ array allocations, GC spikes, or instruction-limit traps
- Choosing between in-heap `mo:core` structures and 64-bit `memory-region` Mops packages
- Writing performance unit tests and `moc -r` latency benchmarks

---

## 1. Package Selection Matrix (Where to Use Each Package)

| Need | Package / Primitive | Complexity | Where to Use |
|---|---|---|---|
| **Relational queries & secondary indices** | `mo:pkg/orm/orm` (`queryByIndex`, `orderByCmp`) | $O(\log N)$ lookup, $O(N \log N)$ sort | Services & repositories querying by `userId`, `status`, or foreign keys |
| **Bounded hot cache (eviction)** | `mo:pkg/lru-cache/lru-cache` (`LruCache<V>`) | $O(\log N)$ lookup, **$O(1)$** LRU eviction | User profiles, exchange rates, session tokens, hot API responses |
| **TTL key-value cache** | `mo:pkg/cache/cache` (`Cache<V>`) | $O(\log N)$ + lazy prune on `get` | Short-lived nonces, rate/quote windows; call `prune(c)` periodically |
| **Fast negative-lookup guard** | `mo:pkg/bloom-filter/bloom-filter` | $O(k)$ bit check | Pre-check before expensive cross-canister or large-map lookups |
| **Fixed-size rolling window** | `mo:pkg/ring-buffer/ring-buffer` | $O(1)$ push/overwrite | Recent metrics, audit trails, sliding rate-limit samples |
| **Job / deadline scheduling** | `mo:pkg/priority-queue/priority-queue` | $O(\log N)$ push/pop | Scheduled tasks, earliest-expiry queues, prioritized job queues |
| **Batching & chunking** | `mo:pkg/batch/batch` | $O(N)$ chunked | Splitting large arrays across async messages to avoid instruction limits |
| **Multi-GB zero-GC storage** | Mops `memory-region`, `memory-hashtable`, `vector`, `hamt` | $O(1)$ / $O(\log_{32} N)$ | Canisters exceeding heap limits or needing zero-GC-pause storage |

---

## 2. Core Latency Rules

1. **Use `queryByIndex` before `.where()`**:
   Never scan the full table with `table.builder().where(...)` when an index exists.
   ```motoko
   // ✅ O(log N) indexed lookup -> fluent filter/sort/paginate
   let page = OrderTable.queryByIndex("userId", userId)
     .where(func(o) { o.status == #paid })
     .orderByCmp(func(a, b) { Nat.compare(b.createdAt, a.createdAt) })
     .paginate(0, 20);
   ```
2. **Never `Array.concat` inside a loop**:
   `Array.concat(arr, [x])` copies the entire array on every iteration ($O(N^2)$). Use `Set.Set<T>` (`O(log N)`), `Queue.Queue<T>` (`O(1)`), or `VarArray` / Mops `vector` instead.
3. **Use `LruCache<V>` for bounded memory**:
   `LruCache` uses an intrusive doubly-linked list + `Map`, giving $O(1)$ eviction and promotion (even when `Time.now()` is constant in unit tests).
   ```motoko
   import LruCache "mo:pkg/lru-cache/lru-cache";

   let cache = LruCache.LruCache<Text>(500); // max 500 entries
   cache.set("user:1", "Alice", ?(60 * 1_000_000_000)); // 60s TTL
   let hit = cache.get("user:1");
   ```
4. **Prune TTL `Cache` on long-lived canisters**:
   `Cache.get(c, key)` lazily removes expired keys on read; call `Cache.prune(c)` in a periodic timer if many keys expire unread.
5. **Sort with `mo:core/Array.sort` (`orderByCmp`)**:
   Always use `orderByCmp` with `Nat.compare` / `Int.compare` / `Text.compare` ($O(N \log N)$), never manual $O(N^2)$ loops.

---

## 3. Unit Testing & Benchmarking Guide

### Unit Tests (`backend/testing/pkg/`)
Test every performance-critical invariant (eviction order, TTL expiry, index accuracy, batch rollback):

```motoko
import Test "mo:pkg/test/test";
import LruCache "mo:pkg/lru-cache/lru-cache";
import Cache "mo:pkg/cache/cache";

// 1. Verify O(1) LRU eviction keeps most recently used keys
let lru = LruCache.LruCache<Nat>(2);
lru.set("a", 1, null);
lru.set("b", 2, null);
ignore lru.get("a");       // promotes "a" to MRU
lru.set("c", 3, null);     // evicts "b" (LRU), keeps "a" and "c"
assert lru.get("b") == null;
assert lru.get("a") == ?1;

// 2. Verify TTL Cache lazy-deletes expired entries
let c = Cache.empty<Nat>();
Cache.set(c, "expired", 42, -1);
assert Cache.get(c, "expired") == null;
assert Cache.size(c) == 0;
```

Run the full Motoko test suite with `-Werror`:
```bash
falcon b:test --local
```

### Latency & Instruction Benchmarking (`moc -r`)
1. Write a standalone benchmark harness using `moc -r` with realistic dataset sizes (e.g. `N = 2,500` hot-key inserts, `2,000` cache evictions).
2. Measure wall-clock time across the exact same workload **before** and **after** optimization:
   ```bash
   cd backend
   MOC=$(mops toolchain bin moc)
   time "$MOC" -r $(mops sources) --package pkg pkg path/to/Bench.mo
   ```
3. On deployed canisters, inspect cycle & instruction consumption via `InternetComputer.performanceCounter(0)` or `falcon c:status --local`.

---

## On-Chain & Network Latency Rules

- **Prefer `query` over `update` for reads**: `query` calls skip consensus (~100–167 ms) vs `update` calls (~1.75–2s). Use **certified variables** for tamperproof reads at query speed.
- **Cache hot data in heap (`transient`)**: Stable memory reads are slower than heap memory; keep hot lookup structures in `transient` heap caches synced with stable storage.
- **No hot-path inter-canister calls**: An inter-canister call inside a query adds at least one consensus round. Sync cross-canister state asynchronously via timers instead.
- **Subnet scheduling**: On heavily loaded subnets, configure `compute_allocation: 1` (1%) so the canister is scheduled at least once every 100 rounds.

---

## Related

| Topic | Path |
|---|---|
| FalconORM 3NF & queries | [`ormStandard/SKILL.md`](../ormStandard/SKILL.md) |
| Testing standard | [`testingStandard/SKILL.md`](../testingStandard/SKILL.md) |
| Cycle costs & pricing | [`cycleCostStandard/SKILL.md`](../cycleCostStandard/SKILL.md) |
| Hub packages | [`packageStandard/SKILL.md`](../packageStandard/SKILL.md) |
| Coding standard (`mo:core`) | [`codingStandard/SKILL.md`](../codingStandard/SKILL.md) |
