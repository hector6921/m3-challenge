#!/usr/bin/env bash
set -euo pipefail

PROJECT_ID="${1:-${GCP_PROJECT_ID:-}}"
if [[ -z "${PROJECT_ID}" ]]; then
  echo "Usage: $0 <PROJECT_ID>  (or set GCP_PROJECT_ID)"; exit 1
fi

services=(
  cloudresourcemanager.googleapis.com
  iam.googleapis.com
  iamcredentials.googleapis.com
  sts.googleapis.com
  run.googleapis.com
  artifactregistry.googleapis.com
  compute.googleapis.com
  vpcaccess.googleapis.com
  secretmanager.googleapis.com
  serviceusage.googleapis.com
  firestore.googleapis.com
)

gcloud config set project "$PROJECT_ID" >/dev/null
gcloud services enable "${services[@]}"
echo "✅ Enabled required services for project: $PROJECT_ID"
