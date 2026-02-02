# Vertex AI Module

variable "provider_project_id" {
  description = "Provider Project ID"
  type        = string
}

variable "enterprise_project_id" {
  description = "Enterprise Project ID"
  type        = string
}

variable "region" {
  description = "Region"
  type        = string
}

variable "labels" {
  description = "Labels"
  type        = map(string)
  default     = {}
}

# Enable Vertex AI API in Provider Project
resource "google_project_service" "vertex_ai_provider" {
  project = var.provider_project_id
  service = "aiplatform.googleapis.com"

  disable_on_destroy = false
}

# Enable Vertex AI API in Enterprise Project
resource "google_project_service" "vertex_ai_enterprise" {
  project = var.enterprise_project_id
  service = "aiplatform.googleapis.com"

  disable_on_destroy = false
}

# Vertex AI Endpoint (example - Gemini Pro)
resource "google_vertex_ai_endpoint" "gemini_endpoint" {
  provider     = google-beta
  project      = var.provider_project_id
  name         = "gemini-pro-endpoint"
  display_name = "Gemini Pro Endpoint"
  location     = var.region
  description  = "Endpoint for Gemini Pro model"

  labels = var.labels

  depends_on = [google_project_service.vertex_ai_provider]
}

# Service Account for Vertex AI
resource "google_service_account" "vertex_ai_sa" {
  project      = var.provider_project_id
  account_id   = "vertex-ai-service-account"
  display_name = "Vertex AI Service Account"
}

# IAM binding for Vertex AI Service Account
resource "google_project_iam_member" "vertex_ai_user" {
  project = var.provider_project_id
  role    = "roles/aiplatform.user"
  member  = "serviceAccount:${google_service_account.vertex_ai_sa.email}"
}

# Outputs
output "vertex_ai_endpoint_id" {
  description = "Vertex AI endpoint ID"
  value       = google_vertex_ai_endpoint.gemini_endpoint.id
}

output "vertex_ai_endpoint_name" {
  description = "Vertex AI endpoint name"
  value       = google_vertex_ai_endpoint.gemini_endpoint.name
}

output "vertex_ai_service_account" {
  description = "Vertex AI service account email"
  value       = google_service_account.vertex_ai_sa.email
}
