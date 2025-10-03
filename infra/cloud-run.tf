resource "google_cloud_run_v2_service" "api" {
  name     = "api-service2"
  location = var.region

  template {
    containers {
      image = "us-central1-docker.pkg.dev/${var.project_id}/apps-3/api:latest"

      env {
        name  = "CORS_ORIGIN"
        value = "https://${var.project_id}.web.app"
      }

      env {
        name  = "FIRESTORE_PROJECT_ID"
        value = var.project_id
      }

      env {
        name  = "REDIS_HOST"
        value = tostring(try(google_redis_instance.cache[0].host, google_compute_instance.redis_vm[0].network_interface[0].network_ip))
      }

      env {
        name  = "GPU_URL"
        value = google_compute_instance.gpu_stub.network_interface[0].network_ip
      }
    }

    vpc_access {
      connector = google_vpc_access_connector.srvless.id
      egress    = "ALL_TRAFFIC"
    }
  }
}
