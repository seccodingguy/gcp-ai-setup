# Organization and Billing
variable "organization_id" {
  description = "GCP Organization ID"
  type        = string
}

variable "billing_account" {
  description = "Billing account ID"
  type        = string
}

variable "folder_id" {
  description = "Optional folder ID to create projects under"
  type        = string
  default     = ""
}

# Project Configuration
variable "project_prefix" {
  description = "Prefix for all project names"
  type        = string
  default     = "cah-agentic-ai"
}

variable "shared_gke_project_id" {
  description = "Project ID for Shared GKE Project"
  type        = string
}

variable "consumer_project_id" {
  description = "Project ID for Consumer Project"
  type        = string
}

variable "apigee_project_id" {
  description = "Project ID for Apigee Project"
  type        = string
}

variable "genai_provider_project_id" {
  description = "Project ID for GenAI Provider Project"
  type        = string
}

variable "gemini_enterprise_project_id" {
  description = "Project ID for Gemini Enterprise Project"
  type        = string
}

# Regional Configuration
variable "region" {
  description = "Primary GCP region"
  type        = string
  default     = "us-central1"
}

variable "zones" {
  description = "Zones for multi-zone deployments"
  type        = list(string)
  default     = ["us-central1-a", "us-central1-b", "us-central1-c"]
}

# Network Configuration
variable "nonprod_vpc_cidr" {
  description = "CIDR range for Cardinal Nonprod VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "gke_subnet_cidr" {
  description = "CIDR range for GKE subnet"
  type        = string
  default     = "10.0.1.0/24"
}

variable "gke_pods_cidr" {
  description = "Secondary CIDR range for GKE pods"
  type        = string
  default     = "10.1.0.0/16"
}

variable "gke_services_cidr" {
  description = "Secondary CIDR range for GKE services"
  type        = string
  default     = "10.2.0.0/16"
}

variable "provider_vpc_cidr" {
  description = "CIDR range for GenAI Provider VPC"
  type        = string
  default     = "10.10.0.0/16"
}

# GKE Configuration
variable "gke_cluster_name" {
  description = "Name of the GKE cluster"
  type        = string
  default     = "agentic-ai-cluster"
}

variable "gke_master_version" {
  description = "Kubernetes version for GKE master"
  type        = string
  default     = "1.28"
}

variable "gke_node_count" {
  description = "Initial number of nodes per zone"
  type        = number
  default     = 1
}

variable "gke_node_machine_type" {
  description = "Machine type for GKE nodes"
  type        = string
  default     = "n1-standard-4"
}

variable "gke_min_node_count" {
  description = "Minimum number of nodes for autoscaling"
  type        = number
  default     = 1
}

variable "gke_max_node_count" {
  description = "Maximum number of nodes for autoscaling"
  type        = number
  default     = 10
}

# Cloud SQL Configuration
variable "cloudsql_instance_name" {
  description = "Name of the Cloud SQL instance"
  type        = string
  default     = "pgvector-embeddings"
}

variable "cloudsql_tier" {
  description = "Cloud SQL instance tier"
  type        = string
  default     = "db-custom-4-16384" # 4 vCPU, 16 GB RAM
}

variable "cloudsql_postgres_version" {
  description = "PostgreSQL version"
  type        = string
  default     = "POSTGRES_15"
}

variable "cloudsql_disk_size" {
  description = "Disk size in GB for Cloud SQL"
  type        = number
  default     = 100
}

variable "cloudsql_backup_enabled" {
  description = "Enable automated backups"
  type        = bool
  default     = true
}

# Cloud Storage Configuration
variable "knowledge_graph_bucket_name" {
  description = "Name of the GCS bucket for knowledge graphs"
  type        = string
}

variable "knowledge_graph_location" {
  description = "Location for knowledge graph bucket"
  type        = string
  default     = "US"
}

# Apigee Configuration
variable "apigee_environment" {
  description = "Apigee environment name"
  type        = string
  default     = "nonprod"
}

variable "apigee_analytics_region" {
  description = "Region for Apigee analytics"
  type        = string
  default     = "us-central1"
}

# VPC Service Controls
variable "enable_vpc_sc" {
  description = "Enable VPC Service Controls"
  type        = bool
  default     = true
}

variable "access_policy_title" {
  description = "Title for Access Context Manager policy"
  type        = string
  default     = "Agentic AI Access Policy"
}

# Labels
variable "labels" {
  description = "Common labels to apply to all resources"
  type        = map(string)
  default = {
    environment = "nonprod"
    project     = "agentic-ai"
    managed_by  = "terraform"
  }
}

# Security Configuration
variable "enable_private_endpoint" {
  description = "Enable private endpoint for GKE"
  type        = bool
  default     = true
}

variable "enable_private_nodes" {
  description = "Enable private nodes for GKE"
  type        = bool
  default     = true
}

variable "master_ipv4_cidr_block" {
  description = "CIDR block for GKE master"
  type        = string
  default     = "172.16.0.0/28"
}

# Vertex AI Configuration
variable "enable_vertex_ai" {
  description = "Enable Vertex AI APIs"
  type        = bool
  default     = true
}
