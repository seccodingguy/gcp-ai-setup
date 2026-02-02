# IAM Module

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

variable "gke_service_account_email" {
  description = "GKE service account email"
  type        = string
}

# Service Account for Agents
resource "google_service_account" "agent_sa" {
  project      = var.shared_gke_project_id
  account_id   = "agentic-ai-agent-sa"
  display_name = "Service Account for Agentic AI Agents"
}

# IAM bindings for Agent SA to access Cloud SQL
resource "google_project_iam_member" "agent_cloudsql_client" {
  project = var.consumer_project_id
  role    = "roles/cloudsql.client"
  member  = "serviceAccount:${google_service_account.agent_sa.email}"
}

# IAM bindings for Agent SA to access Cloud Storage
resource "google_project_iam_member" "agent_storage_viewer" {
  project = var.consumer_project_id
  role    = "roles/storage.objectViewer"
  member  = "serviceAccount:${google_service_account.agent_sa.email}"
}

# IAM bindings for Agent SA to access Secret Manager
resource "google_project_iam_member" "agent_secret_accessor" {
  project = var.consumer_project_id
  role    = "roles/secretmanager.secretAccessor"
  member  = "serviceAccount:${google_service_account.agent_sa.email}"
}

# Service Account for MCP Server
resource "google_service_account" "mcp_sa" {
  project      = var.shared_gke_project_id
  account_id   = "agentic-ai-mcp-sa"
  display_name = "Service Account for MCP Server"
}

# IAM bindings for MCP SA
resource "google_project_iam_member" "mcp_cloudsql_client" {
  project = var.consumer_project_id
  role    = "roles/cloudsql.client"
  member  = "serviceAccount:${google_service_account.mcp_sa.email}"
}

resource "google_project_iam_member" "mcp_storage_admin" {
  project = var.consumer_project_id
  role    = "roles/storage.objectAdmin"
  member  = "serviceAccount:${google_service_account.mcp_sa.email}"
}

# Service Account for Apigee
resource "google_service_account" "apigee_sa" {
  project      = var.apigee_project_id
  account_id   = "agentic-ai-apigee-sa"
  display_name = "Service Account for Apigee Proxies"
}

# IAM bindings for Apigee SA to call Vertex AI
resource "google_project_iam_member" "apigee_vertex_user" {
  project = var.genai_provider_project_id
  role    = "roles/aiplatform.user"
  member  = "serviceAccount:${google_service_account.apigee_sa.email}"
}

# Workload Identity binding for Agent SA
resource "google_service_account_iam_member" "agent_workload_identity" {
  service_account_id = google_service_account.agent_sa.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "serviceAccount:${var.shared_gke_project_id}.svc.id.goog[default/agent-sa]"
}

# Workload Identity binding for MCP SA
resource "google_service_account_iam_member" "mcp_workload_identity" {
  service_account_id = google_service_account.mcp_sa.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "serviceAccount:${var.shared_gke_project_id}.svc.id.goog[default/mcp-sa]"
}

# Outputs
output "agent_service_account_email" {
  description = "Agent service account email"
  value       = google_service_account.agent_sa.email
}

output "mcp_service_account_email" {
  description = "MCP service account email"
  value       = google_service_account.mcp_sa.email
}

output "apigee_service_account_email" {
  description = "Apigee service account email"
  value       = google_service_account.apigee_sa.email
}
