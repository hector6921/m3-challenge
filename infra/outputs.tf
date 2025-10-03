output "api_url" { value = google_cloud_run_v2_service.api.uri }
output "repo" {
  value = "${var.region}-docker.pkg.dev/${var.project_id}/${google_artifact_registry_repository.docker.repository_id}"
}
output "gpu_stub_url" {
  value = "http://${google_compute_instance.gpu_stub.network_interface[0].network_ip}:8000/compute"
}
output "redis_host" {
  value = local.use_memorystore ? google_redis_instance.cache[0].host : google_compute_instance.redis_vm[0].network_interface[0].network_ip
}
