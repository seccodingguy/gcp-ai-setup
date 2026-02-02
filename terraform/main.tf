# Main Terraform configuration for Agentic AI Infrastructure

# Projects Creation (if needed)
module "projects" {
  source = "./modules/projects"

  organization_id = var.organization_id
  billing_account = var.billing_account
  folder_id       = var.folder_id

  shared_gke_project_id       = var.shared_gke_project_id
  consumer_project_id         = var.consumer_project_id
  apigee_project_id           = var.apigee_project_id
  genai_provider_project_id   = var.genai_provider_project_id
  gemini_enterprise_project_id = var.gemini_enterprise_project_id

  labels = var.labels
}

# VPC Networks
module "vpc_nonprod" {
  source = "./modules/vpc"

  project_id   = var.shared_gke_project_id
  network_name = "cardinal-nonprod-vpc"
  region       = var.region

  subnets = [
    {
      name                     = "gke-subnet"
      ip_cidr_range            = var.gke_subnet_cidr
      region                   = var.region
      private_ip_google_access = true
      secondary_ip_ranges = [
        {
          range_name    = "gke-pods"
          ip_cidr_range = var.gke_pods_cidr
        },
        {
          range_name    = "gke-services"
          ip_cidr_range = var.gke_services_cidr
        }
      ]
    }
  ]

  labels = var.labels

  depends_on = [module.projects]
}

module "vpc_provider" {
  source = "./modules/vpc"

  project_id   = var.genai_provider_project_id
  network_name = "genai-provider-vpc"
  region       = var.region

  subnets = [
    {
      name                     = "provider-subnet"
      ip_cidr_range            = "10.10.1.0/24"
      region                   = var.region
      private_ip_google_access = true
      secondary_ip_ranges      = []
    }
  ]

  labels = var.labels

  depends_on = [module.projects]
}

# VPC Peering between Nonprod and Provider VPCs
resource "google_compute_network_peering" "nonprod_to_provider" {
  name         = "nonprod-to-provider-peering"
  network      = module.vpc_nonprod.network_self_link
  peer_network = module.vpc_provider.network_self_link

  depends_on = [module.vpc_nonprod, module.vpc_provider]
}

resource "google_compute_network_peering" "provider_to_nonprod" {
  name         = "provider-to-nonprod-peering"
  network      = module.vpc_provider.network_self_link
  peer_network = module.vpc_nonprod.network_self_link

  depends_on = [module.vpc_nonprod, module.vpc_provider]
}

# Cloud NAT for private GKE nodes
module "cloud_nat" {
  source = "./modules/cloud-nat"

  project_id   = var.shared_gke_project_id
  region       = var.region
  network_name = module.vpc_nonprod.network_name
  router_name  = "cardinal-nonprod-router"

  depends_on = [module.vpc_nonprod]
}

# GKE Cluster
module "gke" {
  source = "./modules/gke"

  project_id         = var.shared_gke_project_id
  cluster_name       = var.gke_cluster_name
  region             = var.region
  zones              = var.zones
  network            = module.vpc_nonprod.network_name
  subnetwork         = "gke-subnet"
  
  master_version     = var.gke_master_version
  node_count         = var.gke_node_count
  machine_type       = var.gke_node_machine_type
  min_node_count     = var.gke_min_node_count
  max_node_count     = var.gke_max_node_count

  enable_private_endpoint  = var.enable_private_endpoint
  enable_private_nodes     = var.enable_private_nodes
  master_ipv4_cidr_block   = var.master_ipv4_cidr_block

  pods_secondary_range_name     = "gke-pods"
  services_secondary_range_name = "gke-services"

  labels = var.labels

  depends_on = [module.vpc_nonprod, module.cloud_nat]
}

# Cloud SQL with PGVector
module "cloudsql" {
  source = "./modules/cloudsql"

  project_id            = var.consumer_project_id
  instance_name         = var.cloudsql_instance_name
  region                = var.region
  database_version      = var.cloudsql_postgres_version
  tier                  = var.cloudsql_tier
  disk_size             = var.cloudsql_disk_size
  backup_enabled        = var.cloudsql_backup_enabled
  
  network_id            = module.vpc_nonprod.network_id
  
  enable_private_ip     = true
  require_ssl           = true

  database_flags = [
    {
      name  = "shared_preload_libraries"
      value = "pgvector"
    }
  ]

  labels = var.labels

  depends_on = [module.vpc_nonprod, module.projects]
}

# Cloud Storage for Knowledge Graphs
module "storage" {
  source = "./modules/storage"

  project_id   = var.consumer_project_id
  bucket_name  = var.knowledge_graph_bucket_name
  location     = var.knowledge_graph_location
  
  storage_class = "STANDARD"
  
  versioning_enabled = true
  
  lifecycle_rules = [
    {
      action_type          = "SetStorageClass"
      action_storage_class = "NEARLINE"
      condition_age        = 90
    }
  ]

  labels = var.labels

  depends_on = [module.projects]
}

# IAM Configuration
module "iam" {
  source = "./modules/iam"

  shared_gke_project_id       = var.shared_gke_project_id
  consumer_project_id         = var.consumer_project_id
  apigee_project_id           = var.apigee_project_id
  genai_provider_project_id   = var.genai_provider_project_id
  gemini_enterprise_project_id = var.gemini_enterprise_project_id

  gke_service_account_email = module.gke.service_account_email
  
  depends_on = [module.projects, module.gke]
}

# Apigee Configuration
module "apigee" {
  source = "./modules/apigee"

  project_id         = var.apigee_project_id
  region             = var.region
  analytics_region   = var.apigee_analytics_region
  environment_name   = var.apigee_environment
  
  network_id         = module.vpc_nonprod.network_id

  labels = var.labels

  depends_on = [module.vpc_nonprod, module.projects]
}

# VPC Service Controls
module "vpc_sc" {
  count  = var.enable_vpc_sc ? 1 : 0
  source = "./modules/vpc-sc"

  organization_id   = var.organization_id
  policy_title      = var.access_policy_title
  
  nonprod_perimeter_projects = [
    var.shared_gke_project_id,
    var.consumer_project_id,
    var.apigee_project_id
  ]
  
  provider_perimeter_projects = [
    var.genai_provider_project_id,
    var.gemini_enterprise_project_id
  ]

  restricted_services = [
    "storage.googleapis.com",
    "sqladmin.googleapis.com",
    "container.googleapis.com",
    "compute.googleapis.com"
  ]

  depends_on = [module.projects]
}

# Vertex AI Configuration
module "vertex_ai" {
  count  = var.enable_vertex_ai ? 1 : 0
  source = "./modules/vertex-ai"

  provider_project_id   = var.genai_provider_project_id
  enterprise_project_id = var.gemini_enterprise_project_id
  region                = var.region

  labels = var.labels

  depends_on = [module.projects]
}
