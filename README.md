# Mini Challenge

**Live URLs**
- Frontend: https://swift-arcadia-318519.web.app
- API: https://api-service2-qegcgm7yna-uc.a.run.app

workflows order

set the following as secrets in Github Actions secrets

- `GCP_WIF_PROVIDER` — Workload Identity Provider resource path
- `GCP_SA_EMAIL` — Service Account email (has roles for Cloud Run Admin, Compute Admin, VPC Access Admin, Artifact Registry Writer, Secret Manager Accessor, Firestore Owner or appropriate)
- `GCP_PROJECT_ID` — Your GCP project id
- `GPU_SHARED_TOKEN` — Any string used by the GPU stub auth
- `FIREBASE_DEPLOY_TOKEN` — `firebase login:ci` output
- `FIREBASE_API_KEY`, `FIREBASE_AUTH_DOMAIN`, `FIREBASE_PROJECT_ID`, `FIREBASE_APP_ID` — Firebase client config
- (Optional) `API_URL`

run bootstrap-gcp-oidc.yml to create a bootstrap role with the necessary admin access to create resource in the GCP api's needed

1. deploy terraform-plan-apply.yml (for the first run comment out cloud-run.tf)
2. run build-and-deploy-api.yml
3. run propagate-api-url.yml
4. (uncomment cloud-run.sh) run terraform-plan-apply.yml again this allows the artifactory to be created and the image pushed before the api gets created otherwise it will fail if the image does not exist.