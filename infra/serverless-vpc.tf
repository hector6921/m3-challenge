resource "google_vpc_access_connector" "srvless" {
  name   = "srvless-conn3"
  region = var.region
  
  subnet {
    name = google_compute_subnetwork.main.name
  }
  min_throughput = 200 
  max_throughput = 300 
}
