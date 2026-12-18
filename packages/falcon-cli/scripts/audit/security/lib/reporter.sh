#!/usr/bin/env bash
# Shared reporter & helpers for modular pre-deploy security checks

FAILURES=0
WARNINGS=0
FIXED=0
FIX_HINTS=()

GREP_EXCLUDES=(
  "--exclude-dir=node_modules"
  "--exclude-dir=.next"
  "--exclude-dir=.git"
  "--exclude-dir=.icp"
  "--exclude-dir=.dfx"
  "--exclude-dir=.mops"
  "--exclude-dir=pkg"
  "--exclude-dir=out"
  "--exclude-dir=target"
  "--exclude-dir=dist"
)

pass()  { printf "  \033[32m[PASS]\033[0m  %s\n" "$1"; }
fixed() { printf "  \033[36m[FIXED]\033[0m %s\n" "$1"; FIXED=$((FIXED + 1)); }
warn()  { printf "  \033[33m[WARN]\033[0m  %s\n" "$1"; WARNINGS=$((WARNINGS + 1)); }
fail()  {
  printf "  \033[31m[FAIL]\033[0m  %s\n" "$1"
  FAILURES=$((FAILURES + 1))
  if [[ -n "${2:-}" ]]; then
    FIX_HINTS+=("$2")
  fi
}
