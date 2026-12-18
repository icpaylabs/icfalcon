#!/usr/bin/env bash
# canister-deploy.sh — Deploy canisters using icp-cli (with dfx fallback and auto-start)
set -euo pipefail

ROOT="${FALCON_ROOT:-$(cd "$(dirname "$0")/../../../.." && pwd)}"
CANISTER="${FALCON_CANISTER:-app}"
ENV="${FALCON_ENV:-local}"
[[ "${FALCON_NETWORK:-}" == "--network ic" ]] && ENV="ic"

EXTRA_ARGS=()
for arg in "$@"; do
  case "$arg" in
    --production|--prod|--ic) ENV="ic" ;;
    --local) ENV="local" ;;
    *) EXTRA_ARGS+=("$arg") ;;
  esac
done

cd "$ROOT"

# Mandatory pre-deploy security & quality gate
if [[ "${FALCON_SKIP_SECURITY_GATE:-0}" != "1" ]]; then
  bash "$ROOT/packages/falcon-cli/scripts/audit/security/pre-deploy-check.sh"
fi

# Auto-ensure replica is running if deploying to local
if [[ "$ENV" == "local" ]]; then
  # shellcheck source=lib/replica.sh
  source "$ROOT/packages/falcon-cli/scripts/lib/replica.sh"
  if ! replica_is_running; then
    echo "==> Local replica is not running — auto-starting local network..."
    start_local_replica
    echo "==> Local network ready on $(replica_api_url)"
  fi
fi

if command -v icp >/dev/null 2>&1 && [[ -f "$ROOT/icp.yaml" ]]; then
  echo "==> Deploying with icp-cli ($CANISTER to $ENV)"
  DEPLOY_OUT="$(icp deploy "$CANISTER" -e "$ENV" ${EXTRA_ARGS[@]+"${EXTRA_ARGS[@]}"} 2>&1)" || {
    if echo "$DEPLOY_OUT" | grep -qi "Insufficient cycles"; then
      REQ_RAW="$(echo "$DEPLOY_OUT" | sed -nE 's/.*Requested:[[:space:]]*([0-9_]+).*/\1/p' | head -n 1 | tr -d '_')"
      AVAIL_RAW="$(echo "$DEPLOY_OUT" | sed -nE 's/.*available balance:[[:space:]]*([0-9_]+).*/\1/p' | head -n 1 | tr -d '_')"
      FMT_REQ="$(awk -v c="${REQ_RAW:-2000000000000}" 'BEGIN { if (c>=1e12) printf "%.2f T", c/1e12; else if (c>=1e9) printf "%.2f B", c/1e9; else printf "%.2f M", c/1e6 }')"
      FMT_AVAIL="$(awk -v c="${AVAIL_RAW:-0}" 'BEGIN { if (c>=1e12) printf "%.2f T", c/1e12; else if (c>=1e9) printf "%.2f B", c/1e9; else printf "%.2f M", c/1e6 }')"
      echo ""
      echo "✗ Insufficient cycles: balance $FMT_AVAIL, need $FMT_REQ." >&2
      echo "  → Run: falcon y:fund (or icp cycles mint --icp 0.5 -e ic)" >&2
      exit 1
    fi
    echo "$DEPLOY_OUT" >&2
    exit 1
  }
  echo "$DEPLOY_OUT"
else
  NET="local"
  [[ "$ENV" == "ic" ]] && NET="ic"
  echo "==> Deploying with dfx fallback ($CANISTER to $NET)"
  cd "$ROOT/backend"
  dfx canister create "$CANISTER" --network "$NET" "$@" 2>/dev/null || true
  dfx build "$CANISTER" --network "$NET" "$@"
  dfx deploy "$CANISTER" --mode=upgrade --wasm-memory-persistence keep --network "$NET" "$@" 2>/dev/null \
    || dfx deploy "$CANISTER" --network "$NET" "$@"
fi

# Sync frontend environment when deploying locally
if [[ "$ENV" == "local" && -d "$ROOT/frontend" ]]; then
  # shellcheck source=lib/replica.sh
  source "$ROOT/packages/falcon-cli/scripts/lib/replica.sh"
  CAN_ID="$(replica_canister_id)"
  HOST="$(replica_api_url)"
  if [[ -n "$CAN_ID" ]]; then
    cat > "$ROOT/frontend/.env.local" <<EOF
NEXT_PUBLIC_CANISTER_ID=$CAN_ID
NEXT_PUBLIC_IC_HOST=$HOST
NEXT_PUBLIC_II_URL=https://identity.ic0.app
EOF
    echo "==> Synced frontend/.env.local: Canister ID ($CAN_ID) at $HOST"
  fi
fi
