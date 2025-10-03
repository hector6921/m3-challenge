# Temporary Bootstrap Service Account (One-Time)

This is the **pre-bootstrap** helper: it creates a short-lived **bootstrap Service Account** with just enough
admin rights to set up OIDC (WIF) and write the necessary secrets. After OIDC is configured, you can delete it.

## Create & Store the Key in GitHub Secrets
```bash
# Auth locally to GCP with project-level admin
gcloud auth login

# Create SA, grant roles, create a key, base64 it, save as repo secret GCP_BOOTSTRAP_SA_KEY
scripts/create_bootstrap_sa.sh <owner>/<repo> --project-id YOUR_GCP_PROJECT
```

This stores:
- `GCP_BOOTSTRAP_SA_KEY` (base64 of the JSON key) in your repo secrets
- `GCP_PROJECT_ID` (for convenience)

Now you can run the **Bootstrap GCP OIDC (One-Time)** workflow, or run **End-to-End Deploy** with `auto_bootstrap_wif=true`.

## Teardown (Cleanup)
After OIDC is working (no more keys required), remove the bootstrap SA and secret:

```bash
scripts/teardown_bootstrap_sa.sh <owner>/<repo> --project-id YOUR_GCP_PROJECT
```
This:
- Removes the roles from the SA
- Deletes all SA keys
- Deletes the SA
- Deletes the `GCP_BOOTSTRAP_SA_KEY` secret in the repo
