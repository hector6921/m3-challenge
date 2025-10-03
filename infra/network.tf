resource "google_compute_network" "main" {
  name                    = "app-net-3"
  auto_create_subnetworks = false
}

resource "google_compute_subnetwork" "main" {
  name          = "app-subnet-3"
  ip_cidr_range = "10.10.0.0/28"
  region        = var.region
  network       = google_compute_network.main.id
}
