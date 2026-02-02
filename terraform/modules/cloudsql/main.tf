# Cloud SQL Module with PGVector

variable "project_id" {
  description = "GCP Project ID"
  type        = string
}

variable "instance_name" {
  description = "Cloud SQL instance name"
  type        = string
}

variable "region" {
  description = "Region for Cloud SQL instance"
  type        = string
}

variable "database_version" {
  description = "PostgreSQL version"
  type        = string
  default     = "POSTGRES_15"
}

variable "tier" {
  description = "Instance tier"
  type        = string
  default     = "db-custom-4-16384"
}

variable "disk_size" {
  description = "Disk size in GB"
  type        = number
  default     = 100
}

variable "backup_enabled" {
  description = "Enable automated backups"
  type        = bool
  default     = true
}

variable "network_id" {
  description = "VPC network ID for private IP"
  type        = string
}

variable "enable_private_ip" {
  description = "Enable private IP"
  type        = bool
  default     = true
}

variable "require_ssl" {
  description = "Require SSL connections"
  type        = bool
  default     = true
}

variable "database_flags" {
  description = "Database flags"
  type = list(object({
    name  = string
    value = string
  }))
  default = []
}

variable "labels" {
  description = "Labels for resources"
  type        = map(string)
  default     = {}
}

# Random password for postgres user
resource "random_password" "postgres_password" {
  length  = 32
  special = true
}

# Private Service Connection for Cloud SQL
resource "google_compute_global_address" "private_ip_address" {
  provider      = google
  project       = var.project_id
  name          = "${var.instance_name}-private-ip"
  purpose       = "VPC_PEERING"
  address_type  = "INTERNAL"
  prefix_length = 16
  network       = var.network_id
}

resource "google_service_networking_connection" "private_vpc_connection" {
  provider                = google
  network                 = var.network_id
  service                 = "servicenetworking.googleapis.com"
  reserved_peering_ranges = [google_compute_global_address.private_ip_address.name]
}

# Cloud SQL Instance
resource "google_sql_database_instance" "postgres" {
  provider         = google
  project          = var.project_id
  name             = var.instance_name
  database_version = var.database_version
  region           = var.region

  settings {
    tier              = var.tier
    availability_type = "REGIONAL"
    disk_size         = var.disk_size
    disk_type         = "PD_SSD"
    disk_autoresize   = true

    # Backup configuration
    backup_configuration {
      enabled                        = var.backup_enabled
      start_time                     = "03:00"
      point_in_time_recovery_enabled = true
      transaction_log_retention_days = 7
      backup_retention_settings {
        retained_backups = 7
        retention_unit   = "COUNT"
      }
    }

    # IP configuration
    ip_configuration {
      ipv4_enabled    = !var.enable_private_ip
      private_network = var.network_id
      require_ssl     = var.require_ssl

      # Authorized networks (for public IP if enabled)
      dynamic "authorized_networks" {
        for_each = var.enable_private_ip ? [] : [
          {
            name  = "allow-all"
            value = "0.0.0.0/0"
          }
        ]
        content {
          name  = authorized_networks.value.name
          value = authorized_networks.value.value
        }
      }
    }

    # Maintenance window
    maintenance_window {
      day          = 7
      hour         = 3
      update_track = "stable"
    }

    # Database flags for PGVector
    dynamic "database_flags" {
      for_each = var.database_flags
      content {
        name  = database_flags.value.name
        value = database_flags.value.value
      }
    }

    # Insights config
    insights_config {
      query_insights_enabled  = true
      query_string_length     = 1024
      record_application_tags = true
      record_client_address   = true
    }

    user_labels = var.labels
  }

  deletion_protection = true

  depends_on = [google_service_networking_connection.private_vpc_connection]
}

# Database for embeddings
resource "google_sql_database" "embeddings" {
  project  = var.project_id
  name     = "embeddings"
  instance = google_sql_database_instance.postgres.name
}

# Database user
resource "google_sql_user" "postgres_user" {
  project  = var.project_id
  name     = "postgres"
  instance = google_sql_database_instance.postgres.name
  password = random_password.postgres_password.result
}

# Additional user for applications
resource "random_password" "app_user_password" {
  length  = 32
  special = true
}

resource "google_sql_user" "app_user" {
  project  = var.project_id
  name     = "app_user"
  instance = google_sql_database_instance.postgres.name
  password = random_password.app_user_password.result
}

# Store passwords in Secret Manager
resource "google_secret_manager_secret" "postgres_password" {
  project   = var.project_id
  secret_id = "${var.instance_name}-postgres-password"

  replication {
    automatic = true
  }

  labels = var.labels
}

resource "google_secret_manager_secret_version" "postgres_password" {
  secret      = google_secret_manager_secret.postgres_password.id
  secret_data = random_password.postgres_password.result
}

resource "google_secret_manager_secret" "app_user_password" {
  project   = var.project_id
  secret_id = "${var.instance_name}-app-user-password"

  replication {
    automatic = true
  }

  labels = var.labels
}

resource "google_secret_manager_secret_version" "app_user_password" {
  secret      = google_secret_manager_secret.app_user_password.id
  secret_data = random_password.app_user_password.result
}

# Outputs
output "instance_name" {
  description = "Cloud SQL instance name"
  value       = google_sql_database_instance.postgres.name
}

output "instance_connection_name" {
  description = "Connection name for Cloud SQL"
  value       = google_sql_database_instance.postgres.connection_name
}

output "connection_name" {
  description = "Full connection name"
  value       = google_sql_database_instance.postgres.connection_name
}

output "private_ip_address" {
  description = "Private IP address"
  value       = google_sql_database_instance.postgres.private_ip_address
}

output "public_ip_address" {
  description = "Public IP address"
  value       = google_sql_database_instance.postgres.public_ip_address
}

output "database_name" {
  description = "Database name"
  value       = google_sql_database.embeddings.name
}

output "postgres_user" {
  description = "PostgreSQL admin user"
  value       = google_sql_user.postgres_user.name
}

output "app_user" {
  description = "Application user"
  value       = google_sql_user.app_user.name
}

output "postgres_password_secret" {
  description = "Secret Manager secret for postgres password"
  value       = google_secret_manager_secret.postgres_password.id
}

output "app_user_password_secret" {
  description = "Secret Manager secret for app user password"
  value       = google_secret_manager_secret.app_user_password.id
}
