# GCP Agentic AI Infrastructure Deployment Script (PowerShell)
# This script deploys the complete infrastructure using Terraform

param(
    [switch]$AutoApprove = $false
)

$ErrorActionPreference = "Stop"

# Colors
function Write-Info {
    param($Message)
    Write-Host "[INFO] $Message" -ForegroundColor Green
}

function Write-Warning-Custom {
    param($Message)
    Write-Host "[WARNING] $Message" -ForegroundColor Yellow
}

function Write-Error-Custom {
    param($Message)
    Write-Host "[ERROR] $Message" -ForegroundColor Red
}

# Check prerequisites
Write-Info "Checking prerequisites..."

# Check if gcloud is installed
if (-not (Get-Command gcloud -ErrorAction SilentlyContinue)) {
    Write-Error-Custom "gcloud CLI is not installed. Please install it first."
    exit 1
}

# Check if terraform is installed
if (-not (Get-Command terraform -ErrorAction SilentlyContinue)) {
    Write-Error-Custom "Terraform is not installed. Please install it first."
    exit 1
}

# Check if kubectl is installed
if (-not (Get-Command kubectl -ErrorAction SilentlyContinue)) {
    Write-Error-Custom "kubectl is not installed. Please install it first."
    exit 1
}

Write-Info "All prerequisites met."

# Navigate to terraform directory
$scriptPath = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location (Join-Path $scriptPath "..\terraform")

# Check if terraform.tfvars exists
if (-not (Test-Path "terraform.tfvars")) {
    Write-Error-Custom "terraform.tfvars not found. Please copy terraform.tfvars.example and configure it."
    exit 1
}

# Initialize Terraform
Write-Info "Initializing Terraform..."
terraform init

# Validate Terraform configuration
Write-Info "Validating Terraform configuration..."
terraform validate

if ($LASTEXITCODE -ne 0) {
    Write-Error-Custom "Terraform configuration is invalid."
    exit 1
}

# Plan Terraform deployment
Write-Info "Creating Terraform plan..."
terraform plan -out=tfplan

# Ask for confirmation
if (-not $AutoApprove) {
    $confirm = Read-Host "Do you want to apply this plan? (yes/no)"
    if ($confirm -ne "yes") {
        Write-Warning-Custom "Deployment cancelled."
        exit 0
    }
}

# Apply Terraform configuration
Write-Info "Applying Terraform configuration..."
terraform apply tfplan

if ($LASTEXITCODE -ne 0) {
    Write-Error-Custom "Terraform apply failed."
    exit 1
}

# Get outputs
Write-Info "Retrieving deployment outputs..."
$gkeClusterName = terraform output -raw gke_cluster_name
$gkeRegion = (terraform output -raw gke_cluster_location) -replace '-[a-z]$', ''
$gkeProject = terraform output -raw shared_gke_project_id
$cloudsqlInstance = terraform output -raw cloudsql_instance_name
$consumerProject = terraform output -raw consumer_project_id

Write-Info "Deployment completed successfully!"
Write-Info ""
Write-Info "========================================"
Write-Info "Deployment Summary"
Write-Info "========================================"
Write-Info "GKE Cluster: $gkeClusterName"
Write-Info "Region: $gkeRegion"
Write-Info "Project: $gkeProject"
Write-Info "Cloud SQL: $cloudsqlInstance"
Write-Info "========================================"
Write-Info ""
Write-Info "Next steps:"
Write-Info "1. Get GKE credentials:"
Write-Info "   gcloud container clusters get-credentials $gkeClusterName --region $gkeRegion --project $gkeProject"
Write-Info ""
Write-Info "2. Configure Cloud SQL PGVector extension:"
Write-Info "   gcloud sql connect $cloudsqlInstance --user=postgres --project $consumerProject"
Write-Info "   Then run: CREATE EXTENSION IF NOT EXISTS vector;"
Write-Info ""
Write-Info "3. Deploy Kubernetes resources:"
Write-Info "   .\deploy-kubernetes.ps1"
Write-Info ""

# Cleanup
Remove-Item tfplan -Force -ErrorAction SilentlyContinue

Write-Info "Done!"
