#!/usr/bin/env bash
# Teardown the temporary bootstrap Service Account and remove stored secret.
# Usage:
#   scripts/teardown_bootstrap_sa.sh <owner>/<repo> --project-id <PROJECT> [--sa-id bootstrap-bot]
set -euo pipefail

if [[ $# -lt 1 ]]; then
  echo "Usage: $0 <owner>/<repo> --project-id <PROJECT> [--sa-id bootstrap-bot]"; exit 1
fi

REPO="$1"; shift
PROJECT_ID=""
SA_ID="bootstrap-bot"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --project-id) PROJECT_ID="$2"; shift 2;;
    --sa-id) SA_ID="$2"; shift 2;;
    *) echo "Unknown arg: $1"; exit 1;;
  esac
done

if [[ -z "$PROJECT_ID" ]]; then echo "Missing --project-id"; exit 1; fi

if ! command -v gh >/dev/null; then
  echo "Install GitHub CLI: https://cli.github.com/"; exit 1
fi

SA_EMAIL="${SA_ID}@${PROJECT_ID}.iam.gserviceaccount.com"
echo "Removing SA: $SA_EMAIL"

# Remove roles
roles=(
  roles/resourcemanager.projectIamAdmin
  roles/iam.serviceAccountAdmin
  roles/iam.serviceAccountKeyAdmin
  roles/iam.workloadIdentityPoolAdmin
  roles/serviceusage.serviceUsageAdmin
)
for r in "${roles[@]}"; do
  gcloud projects remove-iam-policy-binding "$PROJECT_ID" \
    --member="serviceAccount:${SA_EMAIL}" \
    --role="$r" >/dev/null || true
done

# Delete keys
for KEY in $(gcloud iam service-accounts keys list --iam-account "$SA_EMAIL" --format="value(name)" | awk -F/ '{print $NF}'); do
  gcloud iam service-accounts keys delete "$KEY" --iam-account "$SA_EMAIL" -q || true
done

# Delete SA
gcloud iam service-accounts delete "$SA_EMAIL" -q || true

# Remove secret
gh secret delete GCP_BOOTSTRAP_SA_KEY --repo "$REPO" --confirm || true
echo "✅ Teardown complete and GCP_BOOTSTRAP_SA_KEY removed from $REPO"
