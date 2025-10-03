# Workload Identity Federation (GitHub → GCP) Setup

This guide creates:
- A **Workload Identity Pool** and **Provider** that trusts GitHub Actions OIDC
- A **GCP Service Account** with the roles needed for Terraform/Deploy
- A binding that lets your GitHub repo assume the Service Account using OIDC (no JSON key)

## Prereqs
- `gcloud` installed and authenticated (`gcloud auth login`)
- A GCP project with billing enabled
- Your GitHub **owner** (org or user) and **repo name**

## One-command setup
```bash
scripts/setup_wif.sh \  --project-id YOUR_GCP_PROJECT \  --pool github-pool \  --provider github-oidc \  --sa-id deploy-bot \  --github-owner YOUR_GITHUB_OWNER \  --github-repo YOUR_REPO_NAME
```

Outputs:
- **WIF Provider** resource path → use for `GCP_WIF_PROVIDER` secret
- **Service Account** email → use for `GCP_SA_EMAIL` secret

## GitHub Secrets to add
- `GCP_PROJECT_ID` → your project id
- `GCP_WIF_PROVIDER` → output from the script (looks like `projects/123/locations/global/workloadIdentityPools/github-pool/providers/github-oidc`)
- `GCP_SA_EMAIL` → output SA email (e.g. `deploy-bot@PROJECT.iam.gserviceaccount.com`)
- `GPU_SHARED_TOKEN` → any string
- `FIREBASE_*` values and `FIREBASE_DEPLOY_TOKEN`

## What the script creates
- Pool: `workloadIdentityPools/github-pool`
- Provider: issuer `https://token.actions.githubusercontent.com` with attribute mapping for GitHub
- Service Account: `deploy-bot@PROJECT.iam.gserviceaccount.com`
- IAM bindings:
  - Allow GitHub repo `${owner}/${repo}` to impersonate SA (`roles/iam.workloadIdentityUser`)
  - Assign SA roles needed by CI:
    - `roles/run.admin`
    - `roles/artifactregistry.writer`
    - `roles/compute.admin`
    - `roles/vpcaccess.admin`
    - `roles/secretmanager.secretAccessor`
    - `roles/serviceusage.serviceUsageAdmin` (enable APIs via Terraform if needed)
    - `roles/datastore.owner` (manage Firestore database and rules)
```

