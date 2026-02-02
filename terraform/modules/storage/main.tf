# Cloud Storage Module

variable "project_id" {
  description = "GCP Project ID"
  type        = string
}

variable "bucket_name" {
  description = "Bucket name"
  type        = string
}

variable "location" {
  description = "Bucket location"
  type        = string
  default     = "US"
}

variable "storage_class" {
  description = "Storage class"
  type        = string
  default     = "STANDARD"
}

variable "versioning_enabled" {
  description = "Enable versioning"
  type        = bool
  default     = true
}

variable "lifecycle_rules" {
  description = "Lifecycle rules"
  type = list(object({
    action_type          = string
    action_storage_class = string
    condition_age        = number
  }))
  default = []
}

variable "labels" {
  description = "Labels for bucket"
  type        = map(string)
  default     = {}
}

# Cloud Storage Bucket
resource "google_storage_bucket" "bucket" {
  project       = var.project_id
  name          = var.bucket_name
  location      = var.location
  storage_class = var.storage_class
  
  uniform_bucket_level_access = true

  versioning {
    enabled = var.versioning_enabled
  }

  # Lifecycle rules
  dynamic "lifecycle_rule" {
    for_each = var.lifecycle_rules
    content {
      action {
        type          = lifecycle_rule.value.action_type
        storage_class = lifecycle_rule.value.action_storage_class
      }
      condition {
        age = lifecycle_rule.value.condition_age
      }
    }
  }

  # Encryption
  encryption {
    default_kms_key_name = null
  }

  labels = var.labels
}

# IAM binding for bucket
resource "google_storage_bucket_iam_member" "member" {
  bucket = google_storage_bucket.bucket.name
  role   = "roles/storage.objectViewer"
  member = "projectViewer:${var.project_id}"
}

# Outputs
output "bucket_name" {
  description = "Bucket name"
  value       = google_storage_bucket.bucket.name
}

output "bucket_url" {
  description = "Bucket URL"
  value       = google_storage_bucket.bucket.url
}

output "bucket_self_link" {
  description = "Bucket self link"
  value       = google_storage_bucket.bucket.self_link
}
