#!/usr/bin/env bash
# [2/4] Motoko Canister, Mops Supply-Chain & Memory Limit Checklist

echo ""
echo "[2/4] Motoko Canister Checklist"

if [[ ! -d "$BACKEND/src" ]] || ! find "$BACKEND/src" -name "*.mo" -print -quit | grep -q .; then
  pass "No Motoko sources in backend/src (skipped)"
  return 0 2>/dev/null || exit 0
fi

if [[ "$FIX_MODE" == "1" ]]; then
  bash "$ROOT/packages/falcon-cli/scripts/audit/motoko/validate-code.sh" --fix >/dev/null || true
fi

if bash "$ROOT/packages/falcon-cli/scripts/audit/motoko/validate-code.sh" >/dev/null; then
  pass "Motoko code validator & moc --check passed (mo:core, layering, <300 lines)"
else
  fail "Motoko code validator failed" "Run: falcon a:c:m --fix (or falcon p:check fix)"
fi

if [[ -f "$BACKEND/mops.lock" ]] && command -v mops >/dev/null 2>&1; then
  if (cd "$BACKEND" && mops verify >/dev/null 2>&1); then
    pass "mops verify lockfile integrity audit passed"
  else
    fail "mops verify failed (mops.lock mismatch)" "Run: cd backend && mops install"
  fi
fi

PERSISTENT_FILES="$(grep -rlE "persistent[[:space:]]+actor" "$BACKEND/src" --include="*.mo" 2>/dev/null || true)"
PERSISTENT_LEGACY=""
if [[ -n "$PERSISTENT_FILES" ]]; then
  while IFS= read -r pf; do
    if grep -qE "\b(stable[[:space:]]+var|system[[:space:]]+func[[:space:]]+(preupgrade|postupgrade))\b" "$pf"; then
      PERSISTENT_LEGACY="$PERSISTENT_LEGACY ${pf#$BACKEND/src/}"
    fi
  done <<< "$PERSISTENT_FILES"
fi
if [[ -n "$PERSISTENT_LEGACY" ]]; then
  fail "Legacy stable var/preupgrade/postupgrade in persistent actor:$PERSISTENT_LEGACY" "Remove stable var/preupgrade/postupgrade from persistent actor"
else
  pass "Orthogonal persistence clean (no legacy stable var / preupgrade hooks)"
fi

if [[ -f "$BACKEND/canister.yaml" ]]; then
  if grep -q -- "--max-stable-pages 6553600" "$BACKEND/canister.yaml"; then
    pass "Stable memory ceiling set (--max-stable-pages 6553600 / 400 GiB)"
  elif [[ "$FIX_MODE" == "1" ]]; then
    sed -i.bak 's/$(mops sources)/$(mops sources) --max-stable-pages 6553600/' "$BACKEND/canister.yaml" && rm -f "$BACKEND/canister.yaml.bak"
    fixed "Added --max-stable-pages 6553600 to backend/canister.yaml"
  else
    fail "backend/canister.yaml missing --max-stable-pages 6553600" "Run: falcon a:s --fix"
  fi

  if grep -qE "wasm_memory_limit:[[:space:]]*1gib" "$BACKEND/canister.yaml"; then
    pass "Wasm memory limit set to 1 GiB (wasm_memory_limit: 1gib)"
  elif [[ "$FIX_MODE" == "1" ]]; then
    printf "\nsettings:\n  wasm_memory_limit: 1gib\n" >> "$BACKEND/canister.yaml"
    fixed "Added settings.wasm_memory_limit: 1gib to backend/canister.yaml"
  else
    fail "backend/canister.yaml missing settings.wasm_memory_limit: 1gib" "Run: falcon a:s --fix"
  fi
fi

if bash "$ROOT/packages/falcon-cli/scripts/backend/backend-test.sh" >/dev/null 2>&1; then
  pass "Motoko unit tests & icp build passed"
else
  fail "Motoko unit tests or build failed" "Run: falcon b:test --local"
fi
