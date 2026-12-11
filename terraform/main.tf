terraform {
  required_providers {
    google = { source = "hashicorp/google", version = "~> 6.0" }
  }
}

provider "google" {
  project = var.project_id
  region  = var.region
}

resource "google_storage_bucket" "site" {
  name                        = var.bucket_name
  location                    = "US"
  force_destroy               = true
  uniform_bucket_level_access = true

  website {
    main_page_suffix = "index.html"
    not_found_page   = "index.html"
  }
}

# Make the site readable by anyone on the internet
resource "google_storage_bucket_iam_member" "public_read" {
  bucket = google_storage_bucket.site.name
  role   = "roles/storage.objectViewer"
  member = "allUsers"
}

locals {
  build_dir = "${path.module}/../rdicidr/build"
  mime = {
    html = "text/html", js = "application/javascript", css = "text/css",
    json = "application/json", txt = "text/plain", svg = "image/svg+xml",
    png = "image/png", ico = "image/x-icon", map = "application/json"
  }
}

# Upload every file from the React build folder
resource "google_storage_bucket_object" "files" {
  for_each     = fileset(local.build_dir, "**")
  bucket       = google_storage_bucket.site.name
  name         = each.value
  source       = "${local.build_dir}/${each.value}"
  content_type = lookup(local.mime, element(split(".", each.value), length(split(".", each.value)) - 1), "application/octet-stream")
}
