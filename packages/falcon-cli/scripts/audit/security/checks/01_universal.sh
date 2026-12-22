#!/usr/bin/env bash
# [1/4] Universal Security, Rate-Limiting, Leaks & Cycle-Drain Checks

echo ""
echo "[1/4] Universal Security, Rate-Limiting & Cycle-Drain"

CRED_FILES="$(find "$BACKEND" "$FRONTEND/src" -maxdepth 6 \( -name "*.pem" -o -name "identity.json" \) \
  -not -path "*/node_modules/*" -not -path "*/.icp/*" -not -path "*/.dfx/*" 2>/dev/null || true)"
SECRET_HITS="$(grep -rnE "${GREP_EXCLUDES[@]}" \
  --include="*.mo" --include="*.rs" --include="*.ts" --include="*.tsx" \
  --include="*.js" --include="*.jsx" --include="*.yaml" --include="*.toml" \
  "(-----BEGIN [A-Z ]*PRIVATE KEY-----|sk_live_[A-Za-z0-9]{16,}|ghp_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,})" \
  "$BACKEND" "$FRONTEND/src" 2>/dev/null || true)"
PUBLIC_LEAKS="$(grep -rnE "${GREP_EXCLUDES[@]}" \
  --include="*.ts" --include="*.tsx" --include="*.js" --include="*.jsx" \
  "NEXT_PUBLIC_[A-Z0-9_]*(SECRET|PRIVATE_KEY|SERVICE_ROLE|ADMIN_TOKEN|PASSWORD)" \
  "$FRONTEND/src" 2>/dev/null || true)"

if [[ -n "$CRED_FILES" || -n "$SECRET_HITS" || -n "$PUBLIC_LEAKS" ]]; then
  fail "Secrets, credentials, or NEXT_PUBLIC_ secret leaks found" "Remove hardcoded keys/.pem/NEXT_PUBLIC_*_SECRET from source"
else
  pass "No stored .pem files, private keys, or NEXT_PUBLIC_ secret leaks"
fi

if grep -rqE "${GREP_EXCLUDES[@]}" --include="*.mo" --include="*.rs" \
  "(system[[:space:]]+func[[:space:]]+inspect[[:space:]]*\(|#\[inspect_message\])" "$BACKEND" 2>/dev/null; then
  if grep -rqE "${GREP_EXCLUDES[@]}" --include="*.mo" --include="*.rs" \
    "(Blob\.size[[:space:]]*\(|msg_arg_data\(\)\.len)" "$BACKEND" 2>/dev/null; then
    pass "Ingress guard (inspect_message) enforces caller & payload size cap"
  elif [[ "$ENV" == "ic" ]]; then
    fail "Ingress guard missing payload size cap (Blob.size(arg) / msg_arg_data().len())" "Enforce Blob.size(arg) <= 1_048_576 in system func inspect"
  else
    warn "Ingress guard found, but missing payload size cap (Blob.size(arg) <= 1_048_576)"
  fi
elif [[ "$ENV" == "ic" ]]; then
  fail "Missing ingress guard (system func inspect / #[inspect_message])" "Add system func inspect in backend/src/main.mo"
else
  warn "No system func inspect / #[inspect_message] found (required before mainnet)"
fi

if grep -rqE "${GREP_EXCLUDES[@]}" --include="*.mo" --include="*.rs" \
  "(RateLimit|rateLimit|rate_limit|checkRateLimit)" "$BACKEND" 2>/dev/null; then
  pass "Rate limiting guard present in backend"
elif [[ "$ENV" == "ic" ]]; then
  fail "No rate limiting (RateLimit / rate_limit) detected in backend" "Add rate-limit package (falcon add pkg rate-limit)"
else
  warn "No rate limiting detected in backend"
fi

if [[ -f "$BACKEND/src/main.mo" ]] && grep -qE "devConfig[[:space:]]*\(" "$BACKEND/src/main.mo"; then
  fail "MiddlewareAuth.devConfig() enabled in backend/src/main.mo" "Switch to MiddlewareAuth.prodConfig() in backend/src/main.mo"
else
  pass "Production auth mode active (no devConfig() in main.mo)"
fi

PUBLIC_CRON_MO="$(grep -rnE "${GREP_EXCLUDES[@]}" --include="*.mo" \
  "public[[:space:]]+(shared[[:space:]]+(\([^)]+\)[[:space:]]+)?)?func[[:space:]]+(cron|sweep|tick|cleanup)[A-Za-z0-9_]*[[:space:]]*\(" \
  "$BACKEND" 2>/dev/null || true)"
PUBLIC_CRON_RS="$(grep -rnE "${GREP_EXCLUDES[@]}" --include="*.rs" \
  "#\[(ic_cdk::)?update[^\]]*\][[:space:]]*pub[[:space:]]+(async[[:space:]]+)?fn[[:space:]]+(cron|sweep|tick|cleanup)[A-Za-z0-9_]*[[:space:]]*\(" \
  "$BACKEND" 2>/dev/null || true)"

if [[ -n "$PUBLIC_CRON_MO" || -n "$PUBLIC_CRON_RS" ]]; then
  fail "Internal timer/cron/sweep job exposed as public endpoint" "Make cron/sweep/tick/cleanup helpers private"
else
  pass "No public timer/cron/sweep endpoints exposed"
fi
