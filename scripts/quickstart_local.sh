#!/usr/bin/env bash
# Local one-click quickstart: Terraform → Build API → Update Run → Propagate URL → Build Web → Deploy Hosting
# Pre-reqs: gcloud logged in, firebase-tools installed, Node 20+, Docker, Terraform
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# Load single source of truth if present
CONF="$ROOT_DIR/config/project.env"
if [[ -f "$CONF" ]]; then set -a; source "$CONF"; set +a; fi

PROJECT_ID="${PROJECT_ID:-${GCP_PROJECT_ID:-}}"
REGION="${REGION:-us-central1}"
ZONE="${ZONE:-us-central1-a}"
REDIS_MODE="${REDIS_MODE:-vm}"
GPU_SHARED_TOKEN="${GPU_SHARED_TOKEN:-change-me}"

if [[ -z "${PROJECT_ID:-}" ]]; then
  echo "PROJECT_ID (or GCP_PROJECT_ID) must be set in config/project.env or env"; exit 1
fi

echo "▶ Using PROJECT_ID=$PROJECT_ID REGION=$REGION ZONE=$ZONE REDIS_MODE=$REDIS_MODE"

# Ensure firebase project mapping
mkdir -p "$ROOT_DIR/firebase"
printf '{ "projects": { "default": "%s" } }\n' "$PROJECT_ID" > "$ROOT_DIR/firebase/.firebaserc"

# 1) Terraform
pushd "$ROOT_DIR/infra" >/dev/null
cat > env.auto.tfvars <<EOF
project_id       = "${PROJECT_ID}"
region           = "${REGION}"
zone             = "${ZONE}"
redis_mode       = "${REDIS_MODE}"
gpu_shared_token = "${GPU_SHARED_TOKEN}"
EOF
terraform init
terraform apply -auto-approve
popd >/dev/null

# 2) Build & push API
export REPO="${REGION}-docker.pkg.dev/${PROJECT_ID}/apps"
pushd "$ROOT_DIR/api" >/dev/null
export PROJECT_ID FIREBASE_PROJECT_ID="$PROJECT_ID" GPU_SHARED_TOKEN
npm ci
npm run docker:build
npm run docker:push
popd >/dev/null

# 3) Update Cloud Run with latest image
pushd "$ROOT_DIR/infra" >/dev/null
terraform apply -auto-approve
popd >/dev/null

# 4) Resolve Cloud Run URL and write to web/.env
API_URL="$(gcloud run services describe api --region "$REGION" --format='value(uri)')"
if [[ -z "$API_URL" ]]; then echo "Could not resolve Cloud Run URL"; exit 1; fi
echo "API_URL=$API_URL"

mkdir -p "$ROOT_DIR/web"
cat > "$ROOT_DIR/web/.env" <<EOF
VITE_API_URL=${API_URL}
VITE_FIREBASE_API_KEY=${VITE_FIREBASE_API_KEY:-${FIREBASE_API_KEY:-}}
VITE_FIREBASE_AUTH_DOMAIN=${VITE_FIREBASE_AUTH_DOMAIN:-${FIREBASE_AUTH_DOMAIN:-${PROJECT_ID}.firebaseapp.com}}
VITE_FIREBASE_PROJECT_ID=${VITE_FIREBASE_PROJECT_ID:-${FIREBASE_PROJECT_ID:-${PROJECT_ID}}}
VITE_FIREBASE_APP_ID=${VITE_FIREBASE_APP_ID:-${FIREBASE_APP_ID:-}}
EOF

# 5) Build web and deploy hosting + rules
pushd "$ROOT_DIR/web" >/dev/null
npm ci
npm run build
mkdir -p "$ROOT_DIR/firebase/hosting"
cp -r dist/* "$ROOT_DIR/firebase/hosting/"
popd >/dev/null

firebase deploy --only hosting,firestore:rules --project "$PROJECT_ID"

echo "✅ Quickstart complete."
echo "Frontend: https://${PROJECT_ID}.web.app (or project-specific web.app domain)"
echo "API: ${API_URL}"
