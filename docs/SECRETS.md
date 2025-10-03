# GitHub Actions Secrets (Required)

Set these in **Settings → Secrets and variables → Actions**:

- `GCP_WIF_PROVIDER` — Workload Identity Provider resource path
- `GCP_SA_EMAIL` — Service Account email (has roles for Cloud Run Admin, Compute Admin, VPC Access Admin, Artifact Registry Writer, Secret Manager Accessor, Firestore Owner or appropriate)
- `GCP_PROJECT_ID` — Your GCP project id
- `GPU_SHARED_TOKEN` — Any string used by the GPU stub auth
- `FIREBASE_DEPLOY_TOKEN` — `firebase login:ci` output
- `FIREBASE_API_KEY`, `FIREBASE_AUTH_DOMAIN`, `FIREBASE_PROJECT_ID`, `FIREBASE_APP_ID` — Firebase client config
- (Optional) `API_URL` — If you want to override Cloud Run URL for deploy-firebase workflow

> Secrets are injected at build/deploy time only. No secrets are committed back to the repo. The workflows write ephemeral `.env` files during CI runs that are not pushed.


---

## Automating Secrets from CI (Optional)
GitHub's default `GITHUB_TOKEN` **cannot** create or edit repo secrets (security restriction).
If you want a workflow to set secrets for you, create a fine‑grained **Personal Access Token** with
**Actions: Read/Write** and **Secrets: Read/Write** on this repo, add it as a secret named `ADMIN_PAT`,
and run the workflow **“Bootstrap: Add Repo Secrets”**.

⚠️ Avoid putting sensitive values directly in workflow inputs unless necessary; inputs are visible in the UI (they are masked if they match secret patterns, but still handle with care). Prefer setting secrets once and reusing them.


### Optional: Auto-create Bootstrap SA from E2E
If you set `auto_create_bootstrap_sa=true` on the **End-to-End Deploy** workflow and provide:
- `GCP_OWNER_SA_KEY` (a high-privilege JSON key, base64 or raw JSON, with IAM admin rights)
- `ADMIN_PAT` (fine-grained PAT with Actions/Secrets write on this repo)

The workflow will:
1. Create a temporary bootstrap Service Account (`bootstrap-bot`) in your project
2. Grant minimal admin roles required for OIDC bootstrap
3. Create a key, base64 it, and save it as the repo secret `GCP_BOOTSTRAP_SA_KEY`

After the OIDC bootstrap, remove the bootstrap SA using `scripts/teardown_bootstrap_sa.sh` or delete it in GCP.
