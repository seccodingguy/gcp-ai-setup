# VPC Service Controls Module

variable "organization_id" {
  description = "GCP Organization ID"
  type        = string
}

variable "policy_title" {
  description = "Access Policy title"
  type        = string
}

variable "nonprod_perimeter_projects" {
  description = "Projects in nonprod perimeter"
  type        = list(string)
}

variable "provider_perimeter_projects" {
  description = "Projects in provider perimeter"
  type        = list(string)
}

variable "restricted_services" {
  description = "List of restricted services"
  type        = list(string)
  default = [
    "storage.googleapis.com",
    "sqladmin.googleapis.com",
    "container.googleapis.com",
    "compute.googleapis.com"
  ]
}

# Access Context Manager Policy
resource "google_access_context_manager_access_policy" "policy" {
  parent = "organizations/${var.organization_id}"
  title  = var.policy_title
}

# Nonprod Service Perimeter
resource "google_access_context_manager_service_perimeter" "nonprod_perimeter" {
  parent = "accessPolicies/${google_access_context_manager_access_policy.policy.name}"
  name   = "accessPolicies/${google_access_context_manager_access_policy.policy.name}/servicePerimeters/cardinal_nonprod_perimeter"
  title  = "Cardinal Nonprod VPC Perimeter"

  status {
    resources = formatlist("projects/%s", var.nonprod_perimeter_projects)

    restricted_services = var.restricted_services

    # VPC Accessible Services
    vpc_accessible_services {
      enable_restriction = true
      allowed_services   = var.restricted_services
    }

    # Ingress policies
    ingress_policies {
      ingress_from {
        sources {
          resource = "projects/${var.nonprod_perimeter_projects[0]}"
        }
        identity_type = "ANY_IDENTITY"
      }

      ingress_to {
        resources = ["*"]
        operations {
          service_name = "storage.googleapis.com"
          method_selectors {
            method = "*"
          }
        }
      }
    }

    # Egress policies
    egress_policies {
      egress_from {
        identity_type = "ANY_IDENTITY"
      }

      egress_to {
        resources = ["*"]
        operations {
          service_name = "storage.googleapis.com"
          method_selectors {
            method = "*"
          }
        }
      }
    }
  }

  perimeter_type = "PERIMETER_TYPE_REGULAR"
}

# Provider Service Perimeter
resource "google_access_context_manager_service_perimeter" "provider_perimeter" {
  parent = "accessPolicies/${google_access_context_manager_access_policy.policy.name}"
  name   = "accessPolicies/${google_access_context_manager_access_policy.policy.name}/servicePerimeters/genai_provider_perimeter"
  title  = "GenAI Provider VPC Perimeter"

  status {
    resources = formatlist("projects/%s", var.provider_perimeter_projects)

    restricted_services = [
      "aiplatform.googleapis.com",
      "compute.googleapis.com"
    ]

    # VPC Accessible Services
    vpc_accessible_services {
      enable_restriction = true
      allowed_services = [
        "aiplatform.googleapis.com",
        "compute.googleapis.com"
      ]
    }

    # Ingress policies
    ingress_policies {
      ingress_from {
        sources {
          resource = "projects/${var.provider_perimeter_projects[0]}"
        }
        identity_type = "ANY_IDENTITY"
      }

      ingress_to {
        resources = ["*"]
        operations {
          service_name = "aiplatform.googleapis.com"
          method_selectors {
            method = "*"
          }
        }
      }
    }
  }

  perimeter_type = "PERIMETER_TYPE_REGULAR"
}

# Service Perimeter Bridge (to allow communication between perimeters)
resource "google_access_context_manager_service_perimeter" "bridge" {
  parent = "accessPolicies/${google_access_context_manager_access_policy.policy.name}"
  name   = "accessPolicies/${google_access_context_manager_access_policy.policy.name}/servicePerimeters/nonprod_provider_bridge"
  title  = "Bridge between Nonprod and Provider Perimeters"

  status {
    resources = concat(
      formatlist("projects/%s", var.nonprod_perimeter_projects),
      formatlist("projects/%s", var.provider_perimeter_projects)
    )
  }

  perimeter_type = "PERIMETER_TYPE_BRIDGE"

  depends_on = [
    google_access_context_manager_service_perimeter.nonprod_perimeter,
    google_access_context_manager_service_perimeter.provider_perimeter
  ]
}

# Outputs
output "policy_name" {
  description = "Access policy name"
  value       = google_access_context_manager_access_policy.policy.name
}

output "nonprod_perimeter_name" {
  description = "Nonprod perimeter name"
  value       = google_access_context_manager_service_perimeter.nonprod_perimeter.name
}

output "provider_perimeter_name" {
  description = "Provider perimeter name"
  value       = google_access_context_manager_service_perimeter.provider_perimeter.name
}

output "bridge_perimeter_name" {
  description = "Bridge perimeter name"
  value       = google_access_context_manager_service_perimeter.bridge.name
}
