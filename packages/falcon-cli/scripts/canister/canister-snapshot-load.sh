#!/usr/bin/env bash
# Restore a canister snapshot
# Usage: falcon c:sn:load <snapshot-id> [--local]
set -euo pipefail

ROOT="${FALCON_ROOT:-$(cd "$(dirname "$0")/../../../.." && pwd)}"
BACKEND="${FALCON_BACKEND_DIR:-$ROOT/backend}"
CANISTER="${FALCON_CANISTER:-app}"
NETWORK="${FALCON_NETWORK:-}"
ENV="${FALCON_ENV:-local}"
[[ "$NETWORK" == "--network ic" ]] && ENV="ic"
SNAPSHOT_ID="${1:-}"

if [[ -z "$SNAPSHOT_ID" ]]; then
  echo "Usage: falcon c:sn:load <snapshot-id> [--local]" >&2
  exit 1
fi

if command -v icp >/dev/null 2>&1 && [[ -f "$ROOT/icp.yaml" ]]; then
  cd "$ROOT"
  echo "==> Stopping canister $CANISTER ($ENV)..."
  icp canister stop "$CANISTER" -e "$ENV"

  echo "==> Restoring snapshot $SNAPSHOT_ID onto $CANISTER ($ENV)..."
  icp canister snapshot restore "$CANISTER" "$SNAPSHOT_ID" -e "$ENV"

  echo "==> Starting canister $CANISTER ($ENV)..."
  icp canister start "$CANISTER" -e "$ENV"

  echo "✓ Snapshot $SNAPSHOT_ID restored successfully."
  exit 0
fi

cd "$BACKEND"
echo "==> Stopping canister $CANISTER..."
dfx canister stop "$CANISTER" $NETWORK

echo "==> Restoring snapshot $SNAPSHOT_ID onto $CANISTER..."
dfx canister snapshot load "$CANISTER" "$SNAPSHOT_ID" $NETWORK

echo "==> Starting canister $CANISTER..."
dfx canister start "$CANISTER" $NETWORK

echo "✓ Snapshot $SNAPSHOT_ID restored successfully."
