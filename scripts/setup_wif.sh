#!/usr/bin/env bash
# Create Workload Identity Federation (GitHub OIDC) + SA with required roles
# Usage:
# scripts/setup_wif.sh --project-id <PROJECT> --pool github-pool --provider github-oidc \
#   --sa-id deploy-bot --github-owner <OWNER> --github-repo <REPO>
set -euo pipefail

# -------- Args --------
PROJECT_ID=""
POOL_ID="github-pool"
PROVIDER_ID="github-oidc"
SA_ID="deploy-bot"
GITHUB_OWNER=""
GITHUB_REPO=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --project-id) PROJECT_ID="$2"; shift 2;;
    --pool) POOL_ID="$2"; shift 2;;
    --provider) PROVIDER_ID="$2"; shift 2;;
    --sa-id) SA_ID="$2"; shift 2;;
    --github-owner) GITHUB_OWNER="$2"; shift 2;;
    --github-repo) GITHUB_REPO="$2"; shift 2;;
    *) echo "Unknown arg: $1"; exit 1;;
  esac
done

if [[ -z "$PROJECT_ID" || -z "$GITHUB_OWNER" || -z "$GITHUB_REPO" ]]; then
  echo "Required: --project-id, --github-owner, --github-repo"; exit 1
fi

echo "Project: $PROJECT_ID"
echo "Pool: $POOL_ID"
echo "Provider: $PROVIDER_ID"
echo "Service Account ID: $SA_ID"
echo "GitHub Repo: $GITHUB_OWNER/$GITHUB_REPO"

gcloud config set project "$PROJECT_ID" >/dev/null

# Enable common APIs
gcloud services enable iamcredentials.googleapis.com iam.googleapis.com sts.googleapis.com \
  run.googleapis.com artifactregistry.googleapis.com compute.googleapis.com vpcaccess.googleapis.com \
  secretmanager.googleapis.com serviceusage.googleapis.com firestore.googleapis.com >/dev/null

# Create WIF pool (idempotent)
# --- Provider & Pool (create if missing) ---
if ! gcloud iam workload-identity-pools describe "$POOL_ID" --location="global" >/dev/null 2>&1; then
  gcloud iam workload-identity-pools create "$POOL_ID" \
    --location="global" \
    --description="GitHub OIDC pool" \
    --display-name="GitHub OIDC pool"
fi

if ! gcloud iam workload-identity-pools providers describe "$PROVIDER_ID" \
  --location="global" --workload-identity-pool="$POOL_ID" >/dev/null 2>&1; then
  gcloud iam workload-identity-pools providers create-oidc "$PROVIDER_ID" \
    --location="global" \
    --workload-identity-pool="$POOL_ID" \
    --display-name="GitHub Provider" \
    --issuer-uri="https://token.actions.githubusercontent.com" \
    --attribute-mapping="google.subject=assertion.sub,attribute.repository=assertion.repository,attribute.ref=assertion.ref" \
    --attribute-condition="assertion.repository=='${GITHUB_OWNER}/${GITHUB_REPO}'"
fi

# We still can fetch provider name if you want to log it (not used in principalSet)
PROVIDER_RESOURCE="$(gcloud iam workload-identity-pools providers describe "$PROVIDER_ID" \
  --location="global" --workload-identity-pool="$POOL_ID" --format='value(name)')"
echo "WIF Provider: $PROVIDER_RESOURCE"

# --- Compute POOL resource using PROJECT NUMBER (not ID) ---
PROJECT_NUMBER="$(gcloud projects describe "$PROJECT_ID" --format='value(projectNumber)')"
POOL_RESOURCE="projects/${PROJECT_NUMBER}/locations/global/workloadIdentityPools/${POOL_ID}"

# --- Service Account (create if missing) ---
SA_EMAIL="${SA_ID}@${PROJECT_ID}.iam.gserviceaccount.com"
if ! gcloud iam service-accounts describe "$SA_EMAIL" >/dev/null 2>&1; then
  gcloud iam service-accounts create "$SA_ID" --display-name="GitHub Deploy Bot"
fi

# --- Allow GitHub repo to impersonate via WIF (bind to POOL, not provider) ---
gcloud iam service-accounts add-iam-policy-binding "$SA_EMAIL" \
  --role="roles/iam.workloadIdentityUser" \
  --member="principalSet://iam.googleapis.com/${POOL_RESOURCE}/attribute.repository/${GITHUB_OWNER}/${GITHUB_REPO}"

# --- Grant deploy roles to SA (unchanged) ---
roles=(
  roles/run.admin
  roles/artifactregistry.writer
  roles/compute.admin
  roles/vpcaccess.admin
  roles/secretmanager.secretAccessor
  roles/serviceusage.serviceUsageAdmin
  roles/datastore.owner
)
for r in "${roles[@]}"; do
  gcloud projects add-iam-policy-binding "$PROJECT_ID" \
    --member="serviceAccount:${SA_EMAIL}" \
    --role="$r"
done


echo "--------------------------------------"
echo "Success! Use these in GitHub Secrets:"
echo "  GCP_WIF_PROVIDER  = ${PROVIDER_RESOURCE}"
echo "  GCP_SA_EMAIL      = ${SA_EMAIL}"
echo "  GCP_PROJECT_ID    = ${PROJECT_ID}"
