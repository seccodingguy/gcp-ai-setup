# Projects Module

variable "organization_id" {
  description = "GCP Organization ID"
  type        = string
}

variable "billing_account" {
  description = "Billing account ID"
  type        = string
}

variable "folder_id" {
  description = "Folder ID (optional)"
  type        = string
  default     = ""
}

variable "shared_gke_project_id" {
  description = "Shared GKE Project ID"
  type        = string
}

variable "consumer_project_id" {
  description = "Consumer Project ID"
  type        = string
}

variable "apigee_project_id" {
  description = "Apigee Project ID"
  type        = string
}

variable "genai_provider_project_id" {
  description = "GenAI Provider Project ID"
  type        = string
}

variable "gemini_enterprise_project_id" {
  description = "Gemini Enterprise Project ID"
  type        = string
}

variable "labels" {
  description = "Common labels"
  type        = map(string)
  default     = {}
}

# Projects
resource "google_project" "shared_gke" {
  name            = "Shared GKE Project"
  project_id      = var.shared_gke_project_id
  org_id          = var.organization_id
  folder_id       = var.folder_id != "" ? var.folder_id : null
  billing_account = var.billing_account
  labels          = var.labels
}

resource "google_project" "consumer" {
  name            = "Consumer Project"
  project_id      = var.consumer_project_id
  org_id          = var.organization_id
  folder_id       = var.folder_id != "" ? var.folder_id : null
  billing_account = var.billing_account
  labels          = var.labels
}

resource "google_project" "apigee" {
  name            = "Apigee Project"
  project_id      = var.apigee_project_id
  org_id          = var.organization_id
  folder_id       = var.folder_id != "" ? var.folder_id : null
  billing_account = var.billing_account
  labels          = var.labels
}

resource "google_project" "genai_provider" {
  name            = "GenAI Provider Project"
  project_id      = var.genai_provider_project_id
  org_id          = var.organization_id
  folder_id       = var.folder_id != "" ? var.folder_id : null
  billing_account = var.billing_account
  labels          = var.labels
}

resource "google_project" "gemini_enterprise" {
  name            = "Gemini Enterprise Project"
  project_id      = var.gemini_enterprise_project_id
  org_id          = var.organization_id
  folder_id       = var.folder_id != "" ? var.folder_id : null
  billing_account = var.billing_account
  labels          = var.labels
}

# Enable required APIs for Shared GKE Project
resource "google_project_service" "shared_gke_apis" {
  for_each = toset([
    "compute.googleapis.com",
    "container.googleapis.com",
    "servicenetworking.googleapis.com",
    "cloudresourcemanager.googleapis.com",
    "iam.googleapis.com",
    "logging.googleapis.com",
    "monitoring.googleapis.com",
    "artifactregistry.googleapis.com",
  ])

  project            = google_project.shared_gke.project_id
  service            = each.value
  disable_on_destroy = false
}

# Enable required APIs for Consumer Project
resource "google_project_service" "consumer_apis" {
  for_each = toset([
    "compute.googleapis.com",
    "sqladmin.googleapis.com",
    "storage.googleapis.com",
    "servicenetworking.googleapis.com",
    "secretmanager.googleapis.com",
    "cloudresourcemanager.googleapis.com",
  ])

  project            = google_project.consumer.project_id
  service            = each.value
  disable_on_destroy = false
}

# Enable required APIs for Apigee Project
resource "google_project_service" "apigee_apis" {
  for_each = toset([
    "apigee.googleapis.com",
    "compute.googleapis.com",
    "servicenetworking.googleapis.com",
    "cloudresourcemanager.googleapis.com",
  ])

  project            = google_project.apigee.project_id
  service            = each.value
  disable_on_destroy = false
}

# Enable required APIs for GenAI Provider Project
resource "google_project_service" "genai_provider_apis" {
  for_each = toset([
    "aiplatform.googleapis.com",
    "compute.googleapis.com",
    "cloudresourcemanager.googleapis.com",
  ])

  project            = google_project.genai_provider.project_id
  service            = each.value
  disable_on_destroy = false
}

# Enable required APIs for Gemini Enterprise Project
resource "google_project_service" "gemini_enterprise_apis" {
  for_each = toset([
    "aiplatform.googleapis.com",
    "compute.googleapis.com",
    "cloudresourcemanager.googleapis.com",
  ])

  project            = google_project.gemini_enterprise.project_id
  service            = each.value
  disable_on_destroy = false
}

# Outputs
output "shared_gke_project_id" {
  value = google_project.shared_gke.project_id
}

output "consumer_project_id" {
  value = google_project.consumer.project_id
}

output "apigee_project_id" {
  value = google_project.apigee.project_id
}

output "genai_provider_project_id" {
  value = google_project.genai_provider.project_id
}

output "gemini_enterprise_project_id" {
  value = google_project.gemini_enterprise.project_id
}
