#!/usr/bin/env bash
# [4/4] Frontend Static Export, Asset Headers & Mainnet Runway

echo ""
echo "[4/4] Frontend Assets & Mainnet Runway"

if [[ -f "$FRONTEND/public/_headers" ]]; then
  RESERVED_HIT="$(grep -E -i "^[[:space:]]*(Content-Length|Content-Encoding|ETag|Transfer-Encoding|Accept-Ranges|Content-Range|IC-Certificate|IC-CertificateExpression|Location)[[:space:]]*:" "$FRONTEND/public/_headers" || true)"
  if [[ -n "$RESERVED_HIT" ]]; then
    fail "ICP reserved header in frontend/public/_headers: $RESERVED_HIT" "Remove reserved headers from frontend/public/_headers"
  else
    pass "frontend/public/_headers free of ICP-reserved headers"
  fi
elif [[ "$FIX_MODE" == "1" && -d "$FRONTEND/public" ]]; then
  cat > "$FRONTEND/public/_headers" <<'EOF'
/*
  X-Frame-Options: DENY
  X-Content-Type-Options: nosniff
  Referrer-Policy: strict-origin-when-cross-origin

/_next/static/*
  Cache-Control: public, max-age=31536000, immutable

/*.html
  Cache-Control: public, max-age=0, must-revalidate
EOF
  fixed "Created default frontend/public/_headers"
else
  warn "frontend/public/_headers missing (run: falcon a:s --fix)"
fi

if [[ -f "$FRONTEND/public/_redirects" ]] && grep -qE "^/\*[[:space:]]+/index\.html[[:space:]]+200" "$FRONTEND/public/_redirects"; then
  pass "frontend/public/_redirects configures SPA fallback (/* /index.html 200)"
elif [[ "$FIX_MODE" == "1" && -d "$FRONTEND/public" ]]; then
  echo "/*  /index.html  200" > "$FRONTEND/public/_redirects"
  fixed "Created frontend/public/_redirects"
else
  warn "frontend/public/_redirects missing SPA rule (run: falcon a:s --fix)"
fi

NEXT_CFG="$(find "$FRONTEND" -maxdepth 1 -name "next.config.*" -print -quit 2>/dev/null || true)"
if [[ -n "$NEXT_CFG" ]]; then
  if grep -qE "inlineCss:[[:space:]]*true" "$NEXT_CFG"; then
    fail "experimental.inlineCss: true found in $NEXT_CFG" "Remove experimental.inlineCss from $NEXT_CFG"
  elif grep -qE "output:[[:space:]]*[\"']export[\"']" "$NEXT_CFG"; then
    pass "Next.js static export configured (output: 'export', no inlineCss)"
  else
    fail "next.config.* missing output: 'export'" "Add output: 'export' to $NEXT_CFG"
  fi
fi

if [[ "$ENV" == "ic" ]] && command -v icp >/dev/null 2>&1; then
  BAL_OUT="$(icp cycles balance -e ic 2>&1 || true)"
  RAW_BAL="$(echo "$BAL_OUT" | grep -oE '[0-9_]+' | head -n 1 | tr -d '_' || true)"
  if [[ -n "$RAW_BAL" ]]; then
    FMT_BAL="$(awk -v c="$RAW_BAL" 'BEGIN { if (c>=1e12) printf "%.2f T", c/1e12; else if (c>=1e9) printf "%.2f B", c/1e9; else printf "%.2f M", c/1e6 }')"
    if awk -v c="$RAW_BAL" 'BEGIN { exit !(c < 2000000000000) }'; then
      warn "Low mainnet cycles ($FMT_BAL available; fresh canister needs 2.00 T) — run: falcon y:fund"
    else
      pass "Mainnet cycles balance: $FMT_BAL"
    fi
  else
    warn "Could not query mainnet cycles balance (verify identity before ship)"
  fi
fi
