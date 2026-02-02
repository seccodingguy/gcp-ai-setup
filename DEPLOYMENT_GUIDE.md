# Deployment Guide for GCP Agentic AI Infrastructure

## Overview

This guide provides detailed instructions for deploying the **Phase 1** Agentic AI architecture on Google Cloud Platform using the provided Infrastructure as Code (IaC) scripts.

### Phase 1 Context

This is the Phase 1 architecture for the **Accenture AI SDLC Solution**, specifically designed to:
- Support non-production environment only
- Accelerate product development for Isotrac
- Utilize Cardinal's existing tech and tooling stack
- Substantially use GCP infrastructure and services
- Leverage existing GenWizard development servers

### Key Decisions (from 1/13/25 SRB Follow-Up Meeting)

1. **MCP Server**: FastMCP hosted on GKE until Cloud Run is ready
2. **Agent Development**: Using Agent Development Kit, hosted on GKE until Agent Engine is evaluated
3. **Embeddings Storage**: CloudSQL with PGVector extension
4. **Knowledge Graphs**: JSON files on Cloud Storage (temporary until standard storage defined)
5. **API Gateway**: Apigee proxies all Agents, MCP Servers, and LLMs
6. **LLM Access**: Gemini Pro v4 via GenWizard subscription
7. **Data Scope**: Cardinal Health software development-related data only
8. **API Integration**: Follows Cardinal's patterns for approved SaaS solutions

### Communication Protocols
- **External Access**: HTTPS 443 (via Apigee)
- **Internal Communication**: TCP 443/8080/80
- **GitHub Integration**: User/IDE/GitHub Copilot connects via HTTPS 443

## Architecture Components

Based on the architecture diagram (1/13/25 SRB Follow-Up Meeting), the infrastructure includes:

### Cardinal Nonprod VPC Perimeter
1. **Shared GKE Project**
   - GKE cluster with autoscaling
   - Agent 1 and Agent 2 deployments (in separate namespaces)
   - FastMCP server deployment
   - Workload Identity integration

2. **Consumer Project**
   - Cloud SQL PostgreSQL with PGVector extension for embeddings
   - Cloud Storage bucket for knowledge graphs (JSON files)
   - Private Service Connect for secure database access

### Shared Apigee Project
- Apigee API Management
- Agent Proxy for routing requests to agents
- MCP Proxy for Model Context Protocol
- LLM Proxy for Gemini access

### GenAI Provider VPC Perimeter
- Provider Project with Vertex AI Gemini access
- Gemini Enterprise Project with Gemini LLM Proxy
- Private connectivity to nonprod VPC

### Security
- VPC Service Controls with perimeters
- Private GKE cluster with authorized networks
- Workload Identity for pod-to-service authentication
- Secret Manager for credentials

## Prerequisites

### Required Tools
1. **Google Cloud SDK** (gcloud CLI)
   - Install: https://cloud.google.com/sdk/docs/install
   - Version: Latest

2. **Terraform**
   - Install: https://www.terraform.io/downloads
   - Version: 1.5 or higher

3. **kubectl**
   - Install: https://kubernetes.io/docs/tasks/tools/
   - Version: Compatible with GKE version

4. **Git** (for cloning repositories)

### GCP Requirements
1. **Organization Access**
   - Organization Admin role or equivalent
   - Ability to create projects
   - Access Context Manager Admin (for VPC-SC)

2. **Billing Account**
   - Active billing account
   - Billing Account User role

3. **API Access**
   - Ability to enable APIs
   - Quota for compute resources

4. **External Access**
   - Access to Cardinal Health approved SaaS solutions
   - GitHub CAH Repos access
   - Vertex AI API access

5. **Development Tools**
   - Agent Development Kit (for building agents)
   - FastMCP (for Model Context Protocol server)

## Step-by-Step Deployment

### Step 1: Prepare Configuration

1. Navigate to the deployment directory:
   ```powershell
   cd gcp-deployment\terraform
   ```

2. Copy the example variables file:
   ```powershell
   Copy-Item terraform.tfvars.example terraform.tfvars
   ```

3. Edit `terraform.tfvars` with your values:
   ```hcl
   # Organization and Billing
   organization_id = "123456789012"
   billing_account = "ABCDEF-123456-789012"
   
   # Project IDs (must be globally unique)
   shared_gke_project_id       = "cah-agentic-ai-gke-nonprod"
   consumer_project_id         = "cah-agentic-ai-consumer-nonprod"
   apigee_project_id           = "cah-agentic-ai-apigee-nonprod"
   genai_provider_project_id   = "cah-agentic-ai-genai-provider"
   gemini_enterprise_project_id = "cah-agentic-ai-gemini-ent"
   
   # Regional Configuration
   region = "us-central1"
   
   # GKE Configuration
   gke_cluster_name      = "agentic-ai-cluster"
   gke_node_machine_type = "n1-standard-4"
   
   # Cloud SQL Configuration
   cloudsql_instance_name = "pgvector-embeddings"
   
   # Cloud Storage Configuration
   knowledge_graph_bucket_name = "cah-agentic-ai-knowledge-graphs"
   ```

### Step 2: Authenticate with GCP

```powershell
# Login to GCP
gcloud auth login

# Set application default credentials
gcloud auth application-default login

# Verify authentication
gcloud auth list
```

### Step 3: Deploy Infrastructure

#### Option A: Using PowerShell Script (Windows)

```powershell
cd ..\scripts
.\deploy-infrastructure.ps1
```

#### Option B: Using Bash Script (Linux/Mac)

```bash
cd ../scripts
chmod +x deploy-infrastructure.sh
./deploy-infrastructure.sh
```

#### Option C: Manual Terraform Commands

```powershell
cd ..\terraform

# Initialize Terraform
terraform init

# Review the plan
terraform plan

# Apply the configuration
terraform apply
```

### Step 4: Configure Cloud SQL PGVector

After infrastructure deployment, enable PGVector extension:

```powershell
# Get the Cloud SQL instance name from Terraform output
$INSTANCE_NAME = terraform output -raw cloudsql_instance_name
$PROJECT_ID = terraform output -raw consumer_project_id

# Connect to Cloud SQL
gcloud sql connect $INSTANCE_NAME --user=postgres --project=$PROJECT_ID

# In the PostgreSQL prompt, run:
# CREATE EXTENSION IF NOT EXISTS vector;
# \q
```

### Step 5: Get GKE Credentials

```powershell
$CLUSTER_NAME = terraform output -raw gke_cluster_name
$REGION = terraform output -raw gke_cluster_location
$PROJECT_ID = terraform output -raw shared_gke_project_id

gcloud container clusters get-credentials $CLUSTER_NAME --region $REGION --project $PROJECT_ID
```

### Step 6: Deploy Kubernetes Resources

#### Option A: Using PowerShell Script

```powershell
.\deploy-kubernetes.ps1
```

#### Option B: Using Bash Script

```bash
chmod +x deploy-kubernetes.sh
./deploy-kubernetes.sh
```

#### Option C: Manual kubectl Commands

```powershell
cd ..\kubernetes

# Create namespace
kubectl apply -f namespaces\agentic-ai-namespace.yaml

# Update PROJECT_ID in files and apply
# (Replace PROJECT_ID with your actual project ID)
kubectl apply -f namespaces\service-accounts.yaml
kubectl apply -f namespaces\config-map.yaml
kubectl apply -f mcp-server\fastmcp-deployment.yaml
kubectl apply -f agents\agent-1-deployment.yaml
kubectl apply -f agents\agent-2-deployment.yaml
```

### Step 7: Verify Deployment

```powershell
# Check deployment status
kubectl get all -n agentic-ai

# Check pod status
kubectl get pods -n agentic-ai

# View logs
kubectl logs -f deployment/fastmcp-server -n agentic-ai
kubectl logs -f deployment/agent-1 -n agentic-ai
kubectl logs -f deployment/agent-2 -n agentic-ai
```

### Step 8: Configure Apigee

1. Navigate to Apigee console: https://console.cloud.google.com/apigee
2. Select your Apigee project
3. Create API proxies for:
   - Agent Proxy (routes to agents)
   - MCP Proxy (routes to MCP server)
   - Gemini LLM Proxy (routes to Vertex AI)

## Post-Deployment Configuration

### 1. Upload Knowledge Graphs

```powershell
$BUCKET_NAME = terraform output -raw knowledge_graph_bucket_name

# Upload knowledge graph JSON files
gsutil cp knowledge-graphs\*.json gs://$BUCKET_NAME/
```

### 2. Load Embeddings

Connect to Cloud SQL and load your embeddings data into the database.

### 3. Configure Secret Manager

Store sensitive credentials in Secret Manager:

```powershell
# Create secret for database password
gcloud secrets create db-password --data-file=password.txt --project=$CONSUMER_PROJECT

# Grant access to service accounts
gcloud secrets add-iam-policy-binding db-password `
  --member="serviceAccount:agentic-ai-agent-sa@$PROJECT_ID.iam.gserviceaccount.com" `
  --role="roles/secretmanager.secretAccessor" `
  --project=$CONSUMER_PROJECT
```

### 4. Test Connectivity

```powershell
# Port-forward to test services locally
kubectl port-forward svc/fastmcp-service 8080:8080 -n agentic-ai
kubectl port-forward svc/agent-1-service 8001:8000 -n agentic-ai
kubectl port-forward svc/agent-2-service 8002:8000 -n agentic-ai

# Test endpoints
curl http://localhost:8080/health
curl http://localhost:8001/health
curl http://localhost:8002/health
```

## Monitoring and Observability

### Cloud Logging

```powershell
# View GKE logs
gcloud logging read "resource.type=k8s_container AND resource.labels.namespace_name=agentic-ai" --limit 50 --format json

# View Cloud SQL logs
gcloud logging read "resource.type=cloudsql_database" --limit 50 --format json
```

### Cloud Monitoring

1. Navigate to Cloud Console: https://console.cloud.google.com/monitoring
2. Create dashboards for:
   - GKE cluster metrics
   - Cloud SQL performance
   - Apigee traffic

## Troubleshooting

### Common Issues

#### 1. Terraform Apply Fails

**Problem:** "Error creating project"
**Solution:** Ensure you have Organization Admin role and billing account access

**Problem:** "Quota exceeded"
**Solution:** Request quota increase for the resource

#### 2. GKE Pods Not Starting

**Problem:** ImagePullBackOff
**Solution:** Build and push container images to GCR/Artifact Registry

**Problem:** CrashLoopBackOff
**Solution:** Check logs: `kubectl logs POD_NAME -n agentic-ai`

#### 3. Database Connection Issues

**Problem:** Can't connect to Cloud SQL
**Solution:** 
- Verify private IP connectivity
- Check VPC peering
- Verify Workload Identity bindings

#### 4. VPC Service Controls Errors

**Problem:** "Request violates VPC Service Controls"
**Solution:** 
- Check perimeter configuration
- Verify bridge between perimeters
- Add ingress/egress policies

### Useful Commands

```powershell
# Get cluster credentials
gcloud container clusters get-credentials CLUSTER_NAME --region REGION --project PROJECT_ID

# Describe resources
kubectl describe pod POD_NAME -n agentic-ai
kubectl describe deployment DEPLOYMENT_NAME -n agentic-ai

# Execute commands in pods
kubectl exec -it POD_NAME -n agentic-ai -- /bin/bash

# View events
kubectl get events -n agentic-ai --sort-by='.lastTimestamp'

# Check service endpoints
kubectl get endpoints -n agentic-ai
```

## Cleanup

To destroy all resources:

### Option A: Using Script

```powershell
cd scripts
.\cleanup.ps1
```

### Option B: Manual Cleanup

```powershell
# Delete Kubernetes resources
kubectl delete namespace agentic-ai

# Destroy Terraform infrastructure
cd ..\terraform
terraform destroy
```

**WARNING:** This will delete all resources and data permanently!

## Cost Optimization

1. **Right-size GKE nodes**: Adjust `gke_node_machine_type` based on workload
2. **Enable autoscaling**: Already configured with min/max nodes
3. **Use committed use discounts**: For production workloads
4. **Schedule non-production resources**: Turn off during non-business hours
5. **Monitor costs**: Set up billing alerts and budgets

## Security Best Practices

1. **Enable Binary Authorization**: Already configured in GKE
2. **Use Workload Identity**: Already configured for pod authentication
3. **Enable VPC Service Controls**: Already configured with perimeters
4. **Regular security scans**: Use Container Analysis
5. **Rotate credentials**: Regular rotation of service account keys
6. **Audit logging**: Enable and monitor audit logs

## Next Steps

1. Deploy your application code to the agents
2. Configure Apigee policies and rate limiting
3. Set up CI/CD pipelines
4. Configure monitoring and alerting
5. Test end-to-end workflows
6. Document application-specific configuration

## Support

For issues or questions:
1. Check logs using kubectl and Cloud Logging
2. Review Terraform plan output
3. Consult GCP documentation
4. Contact your cloud administrator
