locals {
  use_memorystore = var.redis_mode == "memorystore"
}

resource "google_redis_instance" "cache" {
  count               = local.use_memorystore ? 1 : 0
  name                = "app-redis"
  tier                = "BASIC"
  memory_size_gb      = 1
  region              = var.region
  authorized_network  = google_compute_network.main.id
}

resource "google_compute_instance" "redis_vm" {
  count        = local.use_memorystore ? 0 : 1
  name         = "redis-vm3"
  machine_type = "e2-micro"
  zone         = var.zone
  tags         = ["redis"]
  boot_disk { 
    initialize_params { image = "projects/debian-cloud/global/images/family/debian-12" } 
  }
  network_interface { subnetwork = google_compute_subnetwork.main.name }
  metadata_startup_script = <<-EOT
    #!/usr/bin/env bash
    set -e
    apt-get update -y
    apt-get install -y redis-server
    sed -i 's/^bind .*/bind 0.0.0.0/' /etc/redis/redis.conf
    systemctl enable redis-server && systemctl restart redis-server
  EOT
}

resource "google_compute_firewall" "redis_allow" {
  name    = "allow-redis3"
  network = google_compute_network.main.name
  allow { 
    protocol = "tcp" 
    ports = ["6379"] 
  }
  target_tags   = ["redis"]
  source_ranges = [google_compute_subnetwork.main.ip_cidr_range]
}
