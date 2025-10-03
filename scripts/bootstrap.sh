#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONF="$ROOT_DIR/config/project.env"

if [[ ! -f "$CONF" ]]; then
  echo "Missing config/project.env. Copy the template and edit it first."; exit 1
fi

# shellcheck disable=SC1090
set -a; source "$CONF"; set +a

if [[ -z "${PROJECT_NAME:-}" ]]; then echo "PROJECT_NAME is required"; exit 1; fi
PROJECT_ID="${PROJECT_ID:-${PROJECT_NAME}-proj}"
REGION="${REGION:-us-central1}"
ZONE="${ZONE:-us-central1-a}"
REDIS_MODE="${REDIS_MODE:-vm}"
GPU_SHARED_TOKEN="${GPU_SHARED_TOKEN:-change-me}"

echo "Using:"
echo "  PROJECT_NAME: $PROJECT_NAME"
echo "  PROJECT_ID  : $PROJECT_ID"
echo "  REGION      : $REGION"
echo "  ZONE        : $ZONE"
echo "  REDIS_MODE  : $REDIS_MODE"

# ---------- Generate Terraform vars ----------
TFVARS_DIR="$ROOT_DIR/infra"
mkdir -p "$TFVARS_DIR"
cat > "$TFVARS_DIR/env.auto.tfvars" <<EOF
project_id     = "${PROJECT_ID}"
region         = "${REGION}"
zone           = "${ZONE}"
redis_mode     = "${REDIS_MODE}"
gpu_shared_token = "${GPU_SHARED_TOKEN}"
EOF
echo "Wrote infra/env.auto.tfvars"

# ---------- Root .env (handy for local export) ----------
cat > "$ROOT_DIR/.env" <<EOF
PROJECT_NAME=${PROJECT_NAME}
PROJECT_ID=${PROJECT_ID}
REGION=${REGION}
ZONE=${ZONE}
REDIS_MODE=${REDIS_MODE}
GPU_SHARED_TOKEN=${GPU_SHARED_TOKEN}
EOF
echo "Wrote .env"

# ---------- API env (.env used by docker build scripts) ----------
REPO="${REGION}-docker.pkg.dev/${PROJECT_ID}/apps"
mkdir -p "$ROOT_DIR/api"
cat > "$ROOT_DIR/api/.env" <<EOF
PROJECT_ID=${PROJECT_ID}
REPO=${REPO}
FIREBASE_PROJECT_ID=${PROJECT_ID}
GPU_SHARED_TOKEN=${GPU_SHARED_TOKEN}
EOF
echo "Wrote api/.env"

# ---------- Web env (.env used by Vite build) ----------
FIREBASE_AUTH_DOMAIN="${FIREBASE_AUTH_DOMAIN:-${PROJECT_ID}.firebaseapp.com}"
mkdir -p "$ROOT_DIR/web"
cat > "$ROOT_DIR/web/.env" <<EOF
VITE_API_URL=${VITE_API_URL:-}
VITE_FIREBASE_API_KEY=${FIREBASE_API_KEY:-}
VITE_FIREBASE_AUTH_DOMAIN=${FIREBASE_AUTH_DOMAIN}
VITE_FIREBASE_PROJECT_ID=${PROJECT_ID}
VITE_FIREBASE_APP_ID=${FIREBASE_APP_ID:-}
EOF
echo "Wrote web/.env"

# ---------- Firebase project mapping ----------
mkdir -p "$ROOT_DIR/firebase"
cat > "$ROOT_DIR/firebase/.firebaserc" <<EOF
{ "projects": { "default": "${PROJECT_ID}" } }
EOF
echo "Wrote firebase/.firebaserc"

echo "Bootstrap complete. Next steps:"
echo "  1) gcloud auth login && gcloud auth application-default login"
echo "  2) cd infra && terraform init && terraform apply"
echo "  3) Build & push API: export \$(cat api/.env | xargs) && (cd api && npm ci && npm run docker:build && npm run docker:push)"
echo "  4) Apply again to update Cloud Run image if needed: (cd infra && terraform apply)"
echo "  5) Deploy Firebase: firebase deploy --only hosting,firestore:rules"
