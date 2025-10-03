terraform {
  backend "gcs" {
    bucket = "${var.project_id}"  # your bucket
    prefix = "tf-state"              # directory-like path within the bucket
  }
}
