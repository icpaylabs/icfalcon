#!/usr/bin/env bash
set -euo pipefail

ROOT="${FALCON_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../../.." && pwd)}"
BACKEND="${FALCON_BACKEND_DIR:-$ROOT/backend}"
CANISTER="${FALCON_CANISTER:-app}"
NETWORK="${FALCON_NETWORK:-}"
ENV="${FALCON_ENV:-local}"
[[ "$NETWORK" == "--network ic" ]] && ENV="ic"

METHOD="${1:-}"
shift || true

[[ -n "$METHOD" ]] || { echo "usage: canister:call <method> [candid-args] [--update]"; exit 1; }

UPDATE_FLAG="--query"
ARGS=()

for arg in "$@"; do
  if [[ "$arg" == "--update" ]]; then
    UPDATE_FLAG=""
  else
    ARGS+=("$arg")
  fi
done

if command -v icp >/dev/null 2>&1 && [[ -f "$ROOT/icp.yaml" ]]; then
  cd "$ROOT"
  ICP_ARGS=()
  [[ -n "$UPDATE_FLAG" ]] && ICP_ARGS+=("--query")
  if [[ -n "${ARGS[*]:-}" ]]; then
    exec icp canister call "$CANISTER" -e "$ENV" "$METHOD" "${ARGS[@]}" "${ICP_ARGS[@]}"
  else
    exec icp canister call "$CANISTER" -e "$ENV" "$METHOD" "${ICP_ARGS[@]}"
  fi
fi

cd "$BACKEND"
if [[ -n "${ARGS[*]:-}" ]]; then
  dfx canister call "$CANISTER" "$METHOD" "${ARGS[@]}" $UPDATE_FLAG $NETWORK
else
  dfx canister call "$CANISTER" "$METHOD" $UPDATE_FLAG $NETWORK
fi
