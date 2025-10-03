#!/usr/bin/env bash
# Create a temporary bootstrap Service Account with admin roles,
# generate a JSON key, base64 it, and save to GitHub Actions secrets as GCP_BOOTSTRAP_SA_KEY.
# Also stores GCP_PROJECT_ID as a secret if desired.
#
# Usage:
#   scripts/create_bootstrap_sa.sh <owner>/<repo> --project-id <PROJECT> [--sa-id bootstrap-bot]
#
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

echo "Using project: $PROJECT_ID"
echo "Creating bootstrap SA: ${SA_ID}@${PROJECT_ID}.iam.gserviceaccount.com"

gcloud config set project "$PROJECT_ID" >/dev/null

# Create SA (idempotent)
if ! gcloud iam service-accounts describe "${SA_ID}@${PROJECT_ID}.iam.gserviceaccount.com" >/dev/null 2>&1; then
  gcloud iam service-accounts create "$SA_ID" --display-name="Bootstrap Admin SA for OIDC setup"
else
  echo "Service Account exists"
fi
SA_EMAIL="${SA_ID}@${PROJECT_ID}.iam.gserviceaccount.com"

# Grant roles (admin for bootstrap only; remove after)
roles=(
  roles/resourcemanager.projectIamAdmin
  roles/iam.serviceAccountAdmin
  roles/iam.serviceAccountKeyAdmin
  roles/iam.workloadIdentityPoolAdmin
  roles/serviceusage.serviceUsageAdmin
)
for r in "${roles[@]}"; do
  gcloud projects add-iam-policy-binding "$PROJECT_ID" \
    --member="serviceAccount:${SA_EMAIL}" \
    --role="$r" >/dev/null
  echo "Granted $r"
done

# Create key (one key)
KEY_FILE="$(mktemp)"
gcloud iam service-accounts keys create "$KEY_FILE" --iam-account "$SA_EMAIL" >/dev/null
B64="$(base64 -w0 "$KEY_FILE" 2>/dev/null || base64 "$KEY_FILE")"
rm -f "$KEY_FILE"

# Save to repo secrets
echo -n "$B64" | gh secret set GCP_BOOTSTRAP_SA_KEY --repo "$REPO" --app actions
echo -n "$PROJECT_ID" | gh secret set GCP_PROJECT_ID --repo "$REPO" --app actions
echo "✅ Stored GCP_BOOTSTRAP_SA_KEY and GCP_PROJECT_ID in $REPO"

# Print useful info
cat <<EOF
------------------------------------
Bootstrap SA created:
  SA_EMAIL = ${SA_EMAIL}
  PROJECT  = ${PROJECT_ID}

Next:
  - Run 'Bootstrap GCP OIDC (One-Time)' workflow, or
  - Run 'End-to-End Deploy' with auto_bootstrap_wif=true
Then:
  - Rotate/delete this key and remove the SA once OIDC is set up.
------------------------------------
EOF
