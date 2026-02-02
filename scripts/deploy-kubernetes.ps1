# Deploy Kubernetes resources to GKE cluster (PowerShell)

param(
    [switch]$SkipConfirmation = $false
)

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

# Check if kubectl is configured
try {
    kubectl cluster-info | Out-Null
} catch {
    Write-Error-Custom "kubectl is not configured. Please get GKE credentials first."
    Write-Info "Run: gcloud container clusters get-credentials CLUSTER_NAME --region REGION --project PROJECT_ID"
    exit 1
}

Write-Info "Current cluster: $(kubectl config current-context)"

# Ask for confirmation
if (-not $SkipConfirmation) {
    $confirm = Read-Host "Deploy to this cluster? (yes/no)"
    if ($confirm -ne "yes") {
        Write-Warning-Custom "Deployment cancelled."
        exit 0
    }
}

# Navigate to kubernetes directory
$scriptPath = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location (Join-Path $scriptPath "..\kubernetes")

# Get Terraform outputs for configuration
Set-Location (Join-Path $scriptPath "..\terraform")
try {
    $projectId = terraform output -raw shared_gke_project_id 2>$null
    if (-not $projectId) { $projectId = "PROJECT_ID" }
    
    $cloudsqlIp = terraform output -raw cloudsql_private_ip 2>$null
    if (-not $cloudsqlIp) { $cloudsqlIp = "CLOUDSQL_PRIVATE_IP" }
    
    $bucketName = terraform output -raw knowledge_graph_bucket_name 2>$null
    if (-not $bucketName) { $bucketName = "BUCKET_NAME" }
    
    $apigeeEndpoint = terraform output -raw apigee_endpoint 2>$null
    if (-not $apigeeEndpoint) { $apigeeEndpoint = "https://APIGEE_ORG.apigee.io" }
} catch {
    Write-Warning-Custom "Could not read Terraform outputs. Using default values."
    $projectId = "PROJECT_ID"
    $cloudsqlIp = "CLOUDSQL_PRIVATE_IP"
    $bucketName = "BUCKET_NAME"
    $apigeeEndpoint = "https://APIGEE_ORG.apigee.io"
}

Set-Location (Join-Path $scriptPath "..\kubernetes")

Write-Info "Deploying Kubernetes resources..."

# Create namespace
Write-Info "Creating namespace..."
kubectl apply -f namespaces/agentic-ai-namespace.yaml

# Update and apply service accounts
Write-Info "Configuring service accounts..."
$saContent = Get-Content namespaces/service-accounts.yaml -Raw
$saContent = $saContent -replace 'PROJECT_ID', $projectId
$saContent | kubectl apply -f -

# Update and apply ConfigMap
Write-Info "Creating ConfigMap..."
$cmContent = Get-Content namespaces/config-map.yaml -Raw
$cmContent = $cmContent -replace 'CLOUDSQL_PRIVATE_IP', $cloudsqlIp
$cmContent = $cmContent -replace 'BUCKET_NAME', $bucketName
$cmContent = $cmContent -replace 'https://APIGEE_ORG.apigee.io', $apigeeEndpoint
$cmContent | kubectl apply -f -

Write-Warning-Custom "Note: You need to configure the database password secret manually or use Secret Manager."

# Deploy MCP Server
Write-Info "Deploying FastMCP Server..."
$mcpContent = Get-Content mcp-server/fastmcp-deployment.yaml -Raw
$mcpContent = $mcpContent -replace 'PROJECT_ID', $projectId
$mcpContent | kubectl apply -f -

# Deploy Agents
Write-Info "Deploying Agent 1..."
$agent1Content = Get-Content agents/agent-1-deployment.yaml -Raw
$agent1Content = $agent1Content -replace 'PROJECT_ID', $projectId
$agent1Content | kubectl apply -f -

Write-Info "Deploying Agent 2..."
$agent2Content = Get-Content agents/agent-2-deployment.yaml -Raw
$agent2Content = $agent2Content -replace 'PROJECT_ID', $projectId
$agent2Content | kubectl apply -f -

# Wait for deployments
Write-Info "Waiting for deployments to be ready..."
kubectl wait --for=condition=available --timeout=300s deployment/fastmcp-server -n agentic-ai
kubectl wait --for=condition=available --timeout=300s deployment/agent-1 -n agentic-ai
kubectl wait --for=condition=available --timeout=300s deployment/agent-2 -n agentic-ai

# Show deployment status
Write-Info ""
Write-Info "========================================"
Write-Info "Deployment Status"
Write-Info "========================================"
kubectl get all -n agentic-ai

Write-Info ""
Write-Info "Deployment completed!"
Write-Info ""
Write-Info "To check logs:"
Write-Info "  kubectl logs -f deployment/fastmcp-server -n agentic-ai"
Write-Info "  kubectl logs -f deployment/agent-1 -n agentic-ai"
Write-Info "  kubectl logs -f deployment/agent-2 -n agentic-ai"
Write-Info ""
Write-Info "To access services:"
Write-Info "  kubectl port-forward svc/fastmcp-service 8080:8080 -n agentic-ai"
Write-Info "  kubectl port-forward svc/agent-1-service 8001:8000 -n agentic-ai"
Write-Info "  kubectl port-forward svc/agent-2-service 8002:8000 -n agentic-ai"
