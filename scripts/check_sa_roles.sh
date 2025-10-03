#!/usr/bin/env bash
# Verify the deploy Service Account has required IAM roles at the project level,
# and that key Google Cloud APIs are enabled.
set -euo pipefail

PROJECT_ID="${GCP_PROJECT_ID:-}"
SA_EMAIL="${GCP_SA_EMAIL:-}"
if [[ -z "$PROJECT_ID" || -z "$SA_EMAIL" ]]; then
  echo "::error::GCP_PROJECT_ID and GCP_SA_EMAIL must be provided via env."
  exit 2
fi

echo "🔎 Checking roles for SA: $SA_EMAIL in project: $PROJECT_ID"

required_roles=(
  roles/run.admin
  roles/artifactregistry.writer
  roles/compute.admin
  roles/vpcaccess.admin
  roles/secretmanager.secretAccessor
  roles/serviceusage.serviceUsageAdmin
  roles/datastore.owner
)

# Fetch IAM policy once
POLICY_JSON="$(gcloud projects get-iam-policy "$PROJECT_ID" --format=json)"

missing_roles=()
for role in "${required_roles[@]}"; do
  if ! echo "$POLICY_JSON" | jq -e --arg SA "serviceAccount:${SA_EMAIL}" --arg ROLE "$role" \
      '.bindings[]? | select(.role==$ROLE) | .members[]? | select(.==$SA)' >/dev/null; then
    missing_roles+=("$role")
  fi
done

if (( ${#missing_roles[@]} )); then
  echo "❌ Missing roles for $SA_EMAIL:"
  for r in "${missing_roles[@]}"; do echo "  - $r"; done
  echo "You can grant them with:"
  for r in "${missing_roles[@]}"; do
    echo "  gcloud projects add-iam-policy-binding $PROJECT_ID --member=serviceAccount:$SA_EMAIL --role=$r"
  done
  exit 3
else
  echo "✅ Required roles present."
fi

# Check required services (APIs)
required_services=(
  run.googleapis.com
  artifactregistry.googleapis.com
  compute.googleapis.com
  vpcaccess.googleapis.com
  secretmanager.googleapis.com
  serviceusage.googleapis.com
  firestore.googleapis.com
  iam.googleapis.com
  iamcredentials.googleapis.com
  sts.googleapis.com
)

echo "🔎 Checking required APIs are enabled..."
enabled="$(gcloud services list --enabled --project "$PROJECT_ID" --format='value(config.name)')"
missing_svcs=()
for s in "${required_services[@]}"; do
  if ! grep -qx "$s" <<< "$enabled"; then
    missing_svcs+=("$s")
  fi
done

if (( ${#missing_svcs[@]} )); then
  echo "❌ Missing enabled APIs:"
  for s in "${missing_svcs[@]}"; do echo "  - $s"; done
  echo "Enable them with:"
  echo "  gcloud services enable ${missing_svcs[*]} --project $PROJECT_ID"
  exit 4
else
  echo "✅ Required APIs enabled."
fi

echo "🔐 Pre-flight IAM/API checks passed."
