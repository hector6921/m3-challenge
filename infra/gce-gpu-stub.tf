resource "google_compute_instance" "gpu_stub" {
  name         = "gpu-stub2-a"
  machine_type = "n1-standard-8"
  zone         = var.zone
  tags         = ["gpu-stub"]

  boot_disk {
    initialize_params {
      image = "projects/ubuntu-os-cloud/global/images/family/ubuntu-2204-lts"
    }
  }

  guest_accelerator {
    type  = "nvidia-tesla-t4"
    count = 1
  }

  min_cpu_platform = "Intel Broadwell"

  scheduling {
    on_host_maintenance = "TERMINATE"
    automatic_restart   = true
  }

  metadata = {
    install-nvidia-driver = "true"
  }

  network_interface {
    subnetwork = google_compute_subnetwork.main.name
  }

  metadata_startup_script = file("${path.module}/../gpu-stub/startup.sh")
}

resource "google_compute_firewall" "allow_gpu_stub" {
  name    = "allow-gpu-stub2"
  network = google_compute_network.main.name

  allow {
    protocol = "tcp"
    ports    = ["8000"]
  }

  target_tags   = ["gpu-stub"]
  source_ranges = [google_compute_subnetwork.main.ip_cidr_range]
}

# output "gpu_stub_url" {
#   value = "http://${google_compute_instance.gpu_stub.network_interface[0].network_ip}:8000/compute"
# }
