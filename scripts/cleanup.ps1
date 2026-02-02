# Cleanup Script - Destroys all resources (PowerShell)
# WARNING: This will delete all resources including data!

$ErrorActionPreference = "Stop"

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

Write-Warning-Custom "========================================"
Write-Warning-Custom "WARNING: DESTRUCTIVE OPERATION"
Write-Warning-Custom "========================================"
Write-Warning-Custom "This will DELETE ALL resources including:"
Write-Warning-Custom "  - GKE Cluster"
Write-Warning-Custom "  - Cloud SQL Database"
Write-Warning-Custom "  - Cloud Storage Buckets"
Write-Warning-Custom "  - VPC Networks"
Write-Warning-Custom "  - ALL DATA"
Write-Warning-Custom "========================================"
Write-Warning-Custom ""

$confirm = Read-Host "Type 'DELETE' to confirm destruction"

if ($confirm -ne "DELETE") {
    Write-Info "Cleanup cancelled."
    exit 0
}

# Delete Kubernetes resources first
Write-Info "Deleting Kubernetes resources..."
try {
    kubectl cluster-info | Out-Null
    kubectl delete namespace agentic-ai --ignore-not-found=true
    Write-Info "Kubernetes resources deleted."
} catch {
    Write-Warning-Custom "kubectl not configured, skipping Kubernetes cleanup."
}

# Navigate to terraform directory
$scriptPath = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location (Join-Path $scriptPath "..\terraform")

# Destroy infrastructure
Write-Info "Destroying Terraform infrastructure..."
terraform destroy -auto-approve

if ($LASTEXITCODE -eq 0) {
    Write-Info "All resources destroyed successfully."
} else {
    Write-Error-Custom "Some resources may not have been destroyed. Please check manually."
    exit 1
}

Write-Info "Cleanup completed!"
