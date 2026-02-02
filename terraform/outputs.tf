# Output values for reference

# Project IDs
output "shared_gke_project_id" {
  description = "Shared GKE Project ID"
  value       = var.shared_gke_project_id
}

output "consumer_project_id" {
  description = "Consumer Project ID"
  value       = var.consumer_project_id
}

output "apigee_project_id" {
  description = "Apigee Project ID"
  value       = var.apigee_project_id
}

output "genai_provider_project_id" {
  description = "GenAI Provider Project ID"
  value       = var.genai_provider_project_id
}

# Network Information
output "nonprod_vpc_name" {
  description = "Cardinal Nonprod VPC name"
  value       = module.vpc_nonprod.network_name
}

output "nonprod_vpc_id" {
  description = "Cardinal Nonprod VPC ID"
  value       = module.vpc_nonprod.network_id
}

output "provider_vpc_name" {
  description = "GenAI Provider VPC name"
  value       = module.vpc_provider.network_name
}

# GKE Cluster Information
output "gke_cluster_name" {
  description = "GKE cluster name"
  value       = module.gke.cluster_name
}

output "gke_cluster_endpoint" {
  description = "GKE cluster endpoint"
  value       = module.gke.cluster_endpoint
  sensitive   = true
}

output "gke_cluster_ca_certificate" {
  description = "GKE cluster CA certificate"
  value       = module.gke.cluster_ca_certificate
  sensitive   = true
}

output "gke_service_account" {
  description = "GKE service account email"
  value       = module.gke.service_account_email
}

output "gke_cluster_location" {
  description = "GKE cluster location"
  value       = module.gke.cluster_location
}

# Get cluster credentials command
output "gke_get_credentials_command" {
  description = "Command to get GKE cluster credentials"
  value       = "gcloud container clusters get-credentials ${module.gke.cluster_name} --region ${var.region} --project ${var.shared_gke_project_id}"
}

# Cloud SQL Information
output "cloudsql_instance_name" {
  description = "Cloud SQL instance name"
  value       = module.cloudsql.instance_name
}

output "cloudsql_connection_name" {
  description = "Cloud SQL connection name"
  value       = module.cloudsql.connection_name
}

output "cloudsql_private_ip" {
  description = "Cloud SQL private IP address"
  value       = module.cloudsql.private_ip_address
  sensitive   = true
}

output "cloudsql_instance_connection_string" {
  description = "Cloud SQL instance connection string"
  value       = "postgresql://user:password@${module.cloudsql.private_ip_address}:5432/embeddings"
  sensitive   = true
}

# Cloud Storage Information
output "knowledge_graph_bucket_name" {
  description = "Knowledge graph bucket name"
  value       = module.storage.bucket_name
}

output "knowledge_graph_bucket_url" {
  description = "Knowledge graph bucket URL"
  value       = module.storage.bucket_url
}

# Apigee Information
output "apigee_organization" {
  description = "Apigee organization"
  value       = module.apigee.organization_name
}

output "apigee_environment" {
  description = "Apigee environment"
  value       = module.apigee.environment_name
}

output "apigee_endpoint" {
  description = "Apigee API endpoint"
  value       = module.apigee.api_endpoint
}

# VPC Service Controls
output "vpc_sc_nonprod_perimeter" {
  description = "VPC Service Controls Nonprod Perimeter"
  value       = var.enable_vpc_sc ? module.vpc_sc[0].nonprod_perimeter_name : null
}

output "vpc_sc_provider_perimeter" {
  description = "VPC Service Controls Provider Perimeter"
  value       = var.enable_vpc_sc ? module.vpc_sc[0].provider_perimeter_name : null
}

# Next Steps
output "next_steps" {
  description = "Next steps after infrastructure deployment"
  value = <<-EOT
    Infrastructure deployed successfully!
    
    Next steps:
    1. Get GKE credentials:
       ${module.gke.cluster_location != "" ? "gcloud container clusters get-credentials ${module.gke.cluster_name} --region ${var.region} --project ${var.shared_gke_project_id}" : ""}
    
    2. Deploy Kubernetes resources:
       cd ../scripts
       ./deploy-kubernetes.sh
    
    3. Configure Cloud SQL PGVector extension:
       gcloud sql connect ${module.cloudsql.instance_name} --user=postgres --project ${var.consumer_project_id}
       CREATE EXTENSION IF NOT EXISTS vector;
    
    4. Upload knowledge graphs to GCS:
       gsutil cp knowledge-graphs/*.json gs://${module.storage.bucket_name}/
    
    5. Configure Apigee API proxies using the Apigee console
    
    6. Test agent connectivity
  EOT
}
