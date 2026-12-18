#!/usr/bin/env bash
# pre-deploy-check.sh — Modular, zero-dependency Pre-Deploy Security & Quality Gate
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="${FALCON_ROOT:-$(cd "$SCRIPT_DIR/../../../.." && pwd)}"
BACKEND="$ROOT/backend"
FRONTEND="$ROOT/frontend"
ENV="${FALCON_ENV:-local}"
[[ "${FALCON_NETWORK:-}" == "--network ic" ]] && ENV="ic"

FIX_MODE=0
for arg in "$@"; do
  case "$arg" in
    --fix|fix) FIX_MODE=1 ;;
  esac
done

# shellcheck source=lib/reporter.sh
source "$SCRIPT_DIR/lib/reporter.sh"

echo "==> Falcon Pre-Deploy Security & Quality Gate (env: $ENV, fix: $FIX_MODE)"

for check_script in "$SCRIPT_DIR/checks/"*.sh; do
  # shellcheck source=/dev/null
  source "$check_script"
done

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Security Gate Summary: $FAILURES failure(s), $WARNINGS warning(s), $FIXED fixed"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if [[ "$FAILURES" -gt 0 ]]; then
  echo "✗ Pre-deploy gate FAILED. Fix the issues above before deploying:" >&2
  for hint in "${FIX_HINTS[@]}"; do
    echo "  → $hint" >&2
  done
  exit 1
fi

echo "✓ All hard pre-deploy security & quality checks passed!"
