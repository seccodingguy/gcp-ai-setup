#!/bin/bash

# Deploy Kubernetes resources to GKE cluster

set -e  # Exit on error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

print_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if kubectl is configured
if ! kubectl cluster-info &> /dev/null; then
    print_error "kubectl is not configured. Please get GKE credentials first."
    print_info "Run: gcloud container clusters get-credentials CLUSTER_NAME --region REGION --project PROJECT_ID"
    exit 1
fi

print_info "Current cluster: $(kubectl config current-context)"

# Ask for confirmation
read -p "Deploy to this cluster? (yes/no): " confirm

if [ "$confirm" != "yes" ]; then
    print_warning "Deployment cancelled."
    exit 0
fi

# Navigate to kubernetes directory
cd "$(dirname "$0")/../kubernetes"

# Get Terraform outputs for configuration
cd ../terraform
PROJECT_ID=$(terraform output -raw shared_gke_project_id 2>/dev/null || echo "PROJECT_ID")
CLOUDSQL_IP=$(terraform output -raw cloudsql_private_ip 2>/dev/null || echo "CLOUDSQL_PRIVATE_IP")
BUCKET_NAME=$(terraform output -raw knowledge_graph_bucket_name 2>/dev/null || echo "BUCKET_NAME")
APIGEE_ENDPOINT=$(terraform output -raw apigee_endpoint 2>/dev/null || echo "https://APIGEE_ORG.apigee.io")
cd ../kubernetes

print_info "Deploying Kubernetes resources..."

# Create namespace
print_info "Creating namespace..."
kubectl apply -f namespaces/agentic-ai-namespace.yaml

# Update service accounts with project ID
print_info "Configuring service accounts..."
sed "s/PROJECT_ID/${PROJECT_ID}/g" namespaces/service-accounts.yaml | kubectl apply -f -

# Update and apply ConfigMap
print_info "Creating ConfigMap..."
sed -e "s/CLOUDSQL_PRIVATE_IP/${CLOUDSQL_IP}/g" \
    -e "s/BUCKET_NAME/${BUCKET_NAME}/g" \
    -e "s|https://APIGEE_ORG.apigee.io|${APIGEE_ENDPOINT}|g" \
    namespaces/config-map.yaml | kubectl apply -f -

print_warning "Note: You need to configure the database password secret manually or use Secret Manager."

# Deploy MCP Server
print_info "Deploying FastMCP Server..."
sed "s/PROJECT_ID/${PROJECT_ID}/g" mcp-server/fastmcp-deployment.yaml | kubectl apply -f -

# Deploy Agents
print_info "Deploying Agent 1..."
sed "s/PROJECT_ID/${PROJECT_ID}/g" agents/agent-1-deployment.yaml | kubectl apply -f -

print_info "Deploying Agent 2..."
sed "s/PROJECT_ID/${PROJECT_ID}/g" agents/agent-2-deployment.yaml | kubectl apply -f -

# Wait for deployments
print_info "Waiting for deployments to be ready..."
kubectl wait --for=condition=available --timeout=300s deployment/fastmcp-server -n agentic-ai || true
kubectl wait --for=condition=available --timeout=300s deployment/agent-1 -n agentic-ai || true
kubectl wait --for=condition=available --timeout=300s deployment/agent-2 -n agentic-ai || true

# Show deployment status
print_info ""
print_info "========================================"
print_info "Deployment Status"
print_info "========================================"
kubectl get all -n agentic-ai

print_info ""
print_info "Deployment completed!"
print_info ""
print_info "To check logs:"
print_info "  kubectl logs -f deployment/fastmcp-server -n agentic-ai"
print_info "  kubectl logs -f deployment/agent-1 -n agentic-ai"
print_info "  kubectl logs -f deployment/agent-2 -n agentic-ai"
print_info ""
print_info "To access services:"
print_info "  kubectl port-forward svc/fastmcp-service 8080:8080 -n agentic-ai"
print_info "  kubectl port-forward svc/agent-1-service 8001:8000 -n agentic-ai"
print_info "  kubectl port-forward svc/agent-2-service 8002:8000 -n agentic-ai"
