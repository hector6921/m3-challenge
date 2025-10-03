resource "google_compute_instance" "gpu_stub" {
  name         = "gpu-stub2"
  machine_type = "e2-micro"
  zone         = var.zone
  tags         = ["gpu-stub"]
  boot_disk { 
    initialize_params { 
      image = "projects/debian-cloud/global/images/family/debian-12" 
    } 
  }
  network_interface { subnetwork = google_compute_subnetwork.main.name }
  metadata_startup_script = file("${path.module}/../gpu-stub/startup.sh")
}

resource "google_compute_firewall" "allow_gpu_stub" {
  name    = "allow-gpu-stub2"
  network = google_compute_network.main.name
  allow { 
    protocol = "tcp"
    ports = ["8000"] 
    }
  target_tags   = ["gpu-stub"]
  source_ranges = [google_compute_subnetwork.main.ip_cidr_range]
}

# output "gpu_stub_url" {
#   value = "http://${google_compute_instance.gpu_stub.network_interface[0].network_ip}:8000/compute"
# }
