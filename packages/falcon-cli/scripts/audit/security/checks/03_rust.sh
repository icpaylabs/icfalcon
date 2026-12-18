#!/usr/bin/env bash
# [3/4] Rust Canister Checklist (Auto-Detected when Cargo.toml exists)

echo ""
echo "[3/4] Rust Canister Checklist"

CARGO_FILES="$(find "$ROOT" -maxdepth 3 -name "Cargo.toml" -not -path "*/target/*" 2>/dev/null || true)"
if [[ -z "$CARGO_FILES" ]]; then
  pass "No Cargo.toml detected (Rust checks skipped)"
  return 0 2>/dev/null || exit 0
fi

RUST_BAD_CAST="$(grep -rnE "${GREP_EXCLUDES[@]}" --include="*.rs" \
  "\b(e8s|amount|cycles|balance|price|fee)\b[^;]*\bas[[:space:]]+u32\b" "$ROOT" 2>/dev/null || true)"
if [[ -n "$RUST_BAD_CAST" ]]; then
  fail "Unsafe 'as u32' truncation on financial/cycles math in Rust" "Replace 'as u32' with checked arithmetic / u128"
else
  pass "Rust checked arithmetic / no unsafe 'as u32' financial casts"
fi

if grep -rqE "${GREP_EXCLUDES[@]}" --include="*.rs" "Call::bounded_wait" "$ROOT" 2>/dev/null; then
  pass "Rust inter-canister calls use Call::bounded_wait"
else
  warn "No Call::bounded_wait detected in Rust canisters"
fi

if cargo test --manifest-path "$(echo "$CARGO_FILES" | head -n 1)" >/dev/null 2>&1; then
  pass "Rust cargo test passed"
else
  fail "Rust cargo test failed" "Run: cargo test"
fi
