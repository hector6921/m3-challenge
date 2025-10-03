#!/usr/bin/env bash
# Fetch Cloud Run URL and propagate to web/.env and README.
# Requires: gcloud auth, FIREBASE_PROJECT_ID or PROJECT_ID in env.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONF="$ROOT_DIR/config/project.env"
[[ -f "$CONF" ]] && set -a && source "$CONF" && set +a

PROJECT_ID="${PROJECT_ID:-${FIREBASE_PROJECT_ID:-}}"
REGION="${REGION:-us-central1}"
if [[ -z "${PROJECT_ID:-}" ]]; then
  echo "PROJECT_ID or FIREBASE_PROJECT_ID must be set (in config/project.env or env)"; exit 1
fi

API_URL="$(gcloud run services describe api --region "$REGION" --format='value(uri)')"
if [[ -z "$API_URL" ]]; then echo "Could not resolve Cloud Run service URL"; exit 1; fi
echo "Resolved API_URL: $API_URL"

# Update web/.env (preserve existing file if present)
WEB_ENV="$ROOT_DIR/web/.env"
touch "$WEB_ENV"
# remove existing VITE_API_URL line
grep -v '^VITE_API_URL=' "$WEB_ENV" > "$WEB_ENV.tmp" || true
echo "VITE_API_URL=$API_URL" >> "$WEB_ENV.tmp"
mv "$WEB_ENV.tmp" "$WEB_ENV"
echo "Updated $WEB_ENV"

# Update README: replace 'API: <Cloud Run URL>' or append section
README="$ROOT_DIR/README.md"
if grep -q '^- API: ' "$README"; then
  sed -i.bak -E "s#^- API:.*#- API: ${API_URL}#g" "$README"
else
  cat >> "$README" <<EOF

**Resolved URLs**
- API: ${API_URL}
EOF
fi
echo "Updated README with API URL"

echo "Done. Build and redeploy web to propagate to Hosting."
