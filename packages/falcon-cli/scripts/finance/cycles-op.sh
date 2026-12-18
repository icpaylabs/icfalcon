#!/usr/bin/env bash
set -euo pipefail

SUBCOMMAND="${1:-balance}"
shift || true

ROOT="${FALCON_ROOT:-$(cd "$(dirname "$0")/../../../.." && pwd)}"
CANISTER="${FALCON_CANISTER:-app}"
ENV="${FALCON_ENV:-local}"
[[ "${FALCON_NETWORK:-}" == "--network ic" ]] && ENV="ic"

cd "$ROOT"

if command -v icp >/dev/null 2>&1; then
  case "$SUBCOMMAND" in
    balance|bal)
      OUT="$(icp cycles balance -e "$ENV" "$@" 2>&1 || icp canister status "$CANISTER" -e "$ENV" "$@")"
      RAW="$(echo "$OUT" | grep -oE '[0-9_]+' | head -n 1 | tr -d '_' || true)"
      if [[ -n "$RAW" ]]; then
        FMT="$(awk -v c="$RAW" 'BEGIN { if (c>=1e12) printf "%.2f T", c/1e12; else if (c>=1e9) printf "%.2f B", c/1e9; else printf "%.2f M", c/1e6 }')"
        echo "Cycles Balance ($ENV): $FMT ($RAW cycles)"
      else
        echo "$OUT"
      fi
      ;;
    mint)
      icp cycles mint -e "$ENV" "$@"
      ;;
    transfer|send)
      icp cycles transfer -e "$ENV" "$@"
      ;;
    buy)
      icp cycles buy -e "$ENV" "$@"
      ;;
    topup|top-up)
      icp canister top-up "$CANISTER" -e "$ENV" "$@"
      ;;
    *)
      icp cycles "$SUBCOMMAND" -e "$ENV" "$@"
      ;;
  esac
else
  NET="local"
  [[ "$ENV" == "ic" ]] && NET="ic"
  cd "$ROOT/backend"
  case "$SUBCOMMAND" in
    balance|bal)
      dfx canister status "$CANISTER" --network "$NET" "$@"
      ;;
    topup|top-up)
      dfx canister deposit-cycles "$@" "$CANISTER" --network "$NET"
      ;;
    *)
      echo "Cycles command $SUBCOMMAND not supported by dfx fallback. Please install icp-cli: npm install -g @icp-sdk/icp-cli"
      exit 1
      ;;
  esac
fi
