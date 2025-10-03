resource "google_firestore_database" "default" {
  name        = "fdb2"
  project     = var.project_id
  location_id = var.region
  type        = "FIRESTORE_NATIVE"
}
