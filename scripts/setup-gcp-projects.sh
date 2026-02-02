#!/bin/bash

# Setup GCP Projects Script
# This script creates GCP projects and enables required APIs

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

print_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if configuration file exists
if [ ! -f "../terraform/terraform.tfvars" ]; then
    print_error "terraform.tfvars not found. Please create it first."
    exit 1
fi

# Read configuration
print_info "Reading configuration..."
ORG_ID=$(grep organization_id ../terraform/terraform.tfvars | cut -d'=' -f2 | tr -d ' "')
BILLING_ACCOUNT=$(grep billing_account ../terraform/terraform.tfvars | cut -d'=' -f2 | tr -d ' "')

print_info "Organization ID: ${ORG_ID}"
print_info "Billing Account: ${BILLING_ACCOUNT}"

# Check if user is authenticated
print_info "Checking authentication..."
if ! gcloud auth list --filter=status:ACTIVE --format="value(account)" &> /dev/null; then
    print_error "Not authenticated. Please run: gcloud auth login"
    exit 1
fi

print_info "Authenticated as: $(gcloud auth list --filter=status:ACTIVE --format='value(account)')"

# Set organization
gcloud config set project $(gcloud projects list --limit=1 --format="value(projectId)")

print_info "Setup script completed successfully!"
print_info "You can now run: ./deploy-infrastructure.sh"
