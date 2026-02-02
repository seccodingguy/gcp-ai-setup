#!/bin/bash

# GCP Agentic AI Infrastructure Deployment Script
# This script deploys the complete infrastructure using Terraform

set -e  # Exit on error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Function to print colored output
print_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check prerequisites
print_info "Checking prerequisites..."

# Check if gcloud is installed
if ! command -v gcloud &> /dev/null; then
    print_error "gcloud CLI is not installed. Please install it first."
    exit 1
fi

# Check if terraform is installed
if ! command -v terraform &> /dev/null; then
    print_error "Terraform is not installed. Please install it first."
    exit 1
fi

# Check if kubectl is installed
if ! command -v kubectl &> /dev/null; then
    print_error "kubectl is not installed. Please install it first."
    exit 1
fi

print_info "All prerequisites met."

# Navigate to terraform directory
cd "$(dirname "$0")/../terraform"

# Check if terraform.tfvars exists
if [ ! -f "terraform.tfvars" ]; then
    print_error "terraform.tfvars not found. Please copy terraform.tfvars.example and configure it."
    exit 1
fi

# Initialize Terraform
print_info "Initializing Terraform..."
terraform init

# Validate Terraform configuration
print_info "Validating Terraform configuration..."
terraform validate

if [ $? -ne 0 ]; then
    print_error "Terraform configuration is invalid."
    exit 1
fi

# Plan Terraform deployment
print_info "Creating Terraform plan..."
terraform plan -out=tfplan

# Ask for confirmation
read -p "Do you want to apply this plan? (yes/no): " confirm

if [ "$confirm" != "yes" ]; then
    print_warning "Deployment cancelled."
    exit 0
fi

# Apply Terraform configuration
print_info "Applying Terraform configuration..."
terraform apply tfplan

if [ $? -ne 0 ]; then
    print_error "Terraform apply failed."
    exit 1
fi

# Get outputs
print_info "Retrieving deployment outputs..."
GKE_CLUSTER_NAME=$(terraform output -raw gke_cluster_name)
GKE_REGION=$(terraform output -raw gke_cluster_location | sed 's/-[a-z]$//')
GKE_PROJECT=$(terraform output -raw shared_gke_project_id)
CLOUDSQL_INSTANCE=$(terraform output -raw cloudsql_instance_name)
CONSUMER_PROJECT=$(terraform output -raw consumer_project_id)

print_info "Deployment completed successfully!"
print_info ""
print_info "========================================"
print_info "Deployment Summary"
print_info "========================================"
print_info "GKE Cluster: ${GKE_CLUSTER_NAME}"
print_info "Region: ${GKE_REGION}"
print_info "Project: ${GKE_PROJECT}"
print_info "Cloud SQL: ${CLOUDSQL_INSTANCE}"
print_info "========================================"
print_info ""
print_info "Next steps:"
print_info "1. Get GKE credentials:"
print_info "   gcloud container clusters get-credentials ${GKE_CLUSTER_NAME} --region ${GKE_REGION} --project ${GKE_PROJECT}"
print_info ""
print_info "2. Configure Cloud SQL PGVector extension:"
print_info "   gcloud sql connect ${CLOUDSQL_INSTANCE} --user=postgres --project ${CONSUMER_PROJECT}"
print_info "   Then run: CREATE EXTENSION IF NOT EXISTS vector;"
print_info ""
print_info "3. Deploy Kubernetes resources:"
print_info "   ./deploy-kubernetes.sh"
print_info ""

# Cleanup
rm -f tfplan

print_info "Done!"
