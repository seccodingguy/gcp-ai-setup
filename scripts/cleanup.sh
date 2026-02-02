#!/bin/bash

# Cleanup Script - Destroys all resources
# WARNING: This will delete all resources including data!

set -e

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

print_warning "========================================"
print_warning "WARNING: DESTRUCTIVE OPERATION"
print_warning "========================================"
print_warning "This will DELETE ALL resources including:"
print_warning "  - GKE Cluster"
print_warning "  - Cloud SQL Database"
print_warning "  - Cloud Storage Buckets"
print_warning "  - VPC Networks"
print_warning "  - ALL DATA"
print_warning "========================================"
print_warning ""

read -p "Type 'DELETE' to confirm destruction: " confirm

if [ "$confirm" != "DELETE" ]; then
    print_info "Cleanup cancelled."
    exit 0
fi

# Delete Kubernetes resources first
print_info "Deleting Kubernetes resources..."
if kubectl cluster-info &> /dev/null; then
    kubectl delete namespace agentic-ai --ignore-not-found=true
    print_info "Kubernetes resources deleted."
else
    print_warning "kubectl not configured, skipping Kubernetes cleanup."
fi

# Navigate to terraform directory
cd "$(dirname "$0")/../terraform"

# Destroy infrastructure
print_info "Destroying Terraform infrastructure..."
terraform destroy -auto-approve

if [ $? -eq 0 ]; then
    print_info "All resources destroyed successfully."
else
    print_error "Some resources may not have been destroyed. Please check manually."
    exit 1
fi

print_info "Cleanup completed!"
