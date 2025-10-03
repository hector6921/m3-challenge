#!/usr/bin/env bash
# Verify required GitHub Actions secrets are present in the job environment
set -euo pipefail

missing=()

req=(
  GCP_WIF_PROVIDER
  GCP_SA_EMAIL
  GCP_PROJECT_ID
  GPU_SHARED_TOKEN
  FIREBASE_DEPLOY_TOKEN
  FIREBASE_API_KEY
  FIREBASE_AUTH_DOMAIN
  FIREBASE_PROJECT_ID
  FIREBASE_APP_ID
)

for key in "${req[@]}"; do
  if [[ -z "${!key:-}" ]]; then
    missing+=("$key")
  fi
done

if (( ${#missing[@]} )); then
  echo "❌ Missing required secrets:"
  for m in "${missing[@]}"; do echo "  - $m"; done
  echo "Add them under Settings → Secrets and variables → Actions"
  exit 2
else
  echo "✅ All required secrets are present."
fi
