resource "google_secret_manager_secret" "gpu_token" {
  secret_id = "gpu-shared-token-3"
  replication {
    auto {}
  }
}

resource "google_secret_manager_secret_version" "gpu_token_v" {
  secret      = google_secret_manager_secret.gpu_token.id
  secret_data = var.gpu_shared_token
}
