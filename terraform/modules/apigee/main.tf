# Apigee Module

variable "project_id" {
  description = "Apigee Project ID"
  type        = string
}

variable "region" {
  description = "Primary region"
  type        = string
}

variable "analytics_region" {
  description = "Analytics region"
  type        = string
}

variable "environment_name" {
  description = "Apigee environment name"
  type        = string
  default     = "nonprod"
}

variable "network_id" {
  description = "VPC network ID"
  type        = string
}

variable "labels" {
  description = "Labels"
  type        = map(string)
  default     = {}
}

# Apigee Organization
resource "google_apigee_organization" "org" {
  project_id                           = var.project_id
  analytics_region                     = var.analytics_region
  runtime_type                         = "CLOUD"
  billing_type                         = "PAYG"
  authorized_network                   = var.network_id
  runtime_database_encryption_key_name = null

  properties {
    property {
      name  = "features.hybrid.enabled"
      value = "false"
    }
    property {
      name  = "features.mart.connect.enabled"
      value = "true"
    }
  }
}

# Apigee Environment
resource "google_apigee_environment" "env" {
  org_id       = google_apigee_organization.org.id
  name         = var.environment_name
  description  = "Nonprod environment for Agentic AI"
  display_name = var.environment_name
}

# Apigee Instance
resource "google_apigee_instance" "instance" {
  name     = "${var.environment_name}-instance"
  location = var.region
  org_id   = google_apigee_organization.org.id
}

# Apigee Environment Attachment
resource "google_apigee_environment_iam_member" "env_admin" {
  org_id = google_apigee_organization.org.id
  env_id = google_apigee_environment.env.name
  role   = "roles/apigee.environmentAdmin"
  member = "serviceAccount:${var.project_id}@appspot.gserviceaccount.com"
}

# Outputs
output "organization_name" {
  description = "Apigee organization name"
  value       = google_apigee_organization.org.name
}

output "organization_id" {
  description = "Apigee organization ID"
  value       = google_apigee_organization.org.id
}

output "environment_name" {
  description = "Apigee environment name"
  value       = google_apigee_environment.env.name
}

output "instance_name" {
  description = "Apigee instance name"
  value       = google_apigee_instance.instance.name
}

output "api_endpoint" {
  description = "Apigee API endpoint"
  value       = "https://${google_apigee_organization.org.name}.apigee.io"
}
