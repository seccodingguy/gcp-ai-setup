# GCP Agentic AI Infrastructure - Quick Start

## What Was Created

A complete Infrastructure as Code (IaC) solution for deploying the Agentic AI architecture shown in your diagram on Google Cloud Platform.

## Directory Structure

```
gcp-deployment/
├── README.md                          # Overview and setup instructions
├── DEPLOYMENT_GUIDE.md               # Detailed deployment guide
├── terraform/                        # Terraform IaC scripts
│   ├── main.tf                       # Main configuration
│   ├── variables.tf                  # Input variables
│   ├── outputs.tf                    # Output values
│   ├── providers.tf                  # Provider configuration
│   ├── terraform.tfvars.example      # Example variables file
│   └── modules/                      # Terraform modules
│       ├── projects/                 # GCP project creation
│       ├── vpc/                      # VPC networking
│       ├── gke/                      # GKE cluster
│       ├── cloudsql/                 # Cloud SQL with PGVector
│       ├── storage/                  # Cloud Storage buckets
│       ├── cloud-nat/                # Cloud NAT for private nodes
│       ├── apigee/                   # Apigee API Gateway
│       ├── iam/                      # IAM roles and service accounts
│       ├── vpc-sc/                   # VPC Service Controls
│       └── vertex-ai/                # Vertex AI configuration
├── kubernetes/                       # Kubernetes manifests
│   ├── namespaces/                   # Namespace and config
│   │   ├── agentic-ai-namespace.yaml
│   │   ├── service-accounts.yaml
│   │   └── config-map.yaml
│   ├── agents/                       # Agent deployments
│   │   ├── agent-1-deployment.yaml
│   │   └── agent-2-deployment.yaml
│   └── mcp-server/                   # MCP server deployment
│       └── fastmcp-deployment.yaml
└── scripts/                          # Deployment scripts
    ├── deploy-infrastructure.sh      # Bash deployment script
    ├── deploy-infrastructure.ps1     # PowerShell deployment script
    ├── deploy-kubernetes.sh          # Bash K8s deployment
    ├── deploy-kubernetes.ps1         # PowerShell K8s deployment
    ├── setup-gcp-projects.sh         # Project setup script
    ├── cleanup.sh                    # Bash cleanup script
    └── cleanup.ps1                   # PowerShell cleanup script
```

## Architecture Components Deployed

### Phase 1 Architecture - Accenture AI SDLC Solution

This deployment supports the **Phase 1** non-production environment for accelerating Isotrac product development.

**Key Technologies:**
- **Agent Development Kit**: For building AI agents
- **FastMCP**: Model Context Protocol server
- **Vertex AI**: Direct Gemini Pro LLM access
- **CloudSQL with PGVector**: For embeddings storage
- **GCS JSON**: For knowledge graphs storage

### 1. Cardinal Nonprod VPC Perimeter
- **Shared GKE Project**
  - Private GKE cluster with autoscaling (n1-standard-4 nodes)
  - Agent 1 and Agent 2 (built with Agent Development Kit)
  - FastMCP server deployment
  - Workload Identity enabled
  - Cloud NAT for internet access
  - Internal ports: TCP 443/8080/80

- **Consumer Project**
  - Cloud SQL PostgreSQL 15 with PGVector extension (embeddings)
  - Private IP connectivity
  - Automated backups enabled
  - Cloud Storage bucket for knowledge graphs (JSON format)
  - Secret Manager for credentials
  - Communication: TCP 443/8080/80

### 2. Shared Apigee Project
- Apigee organization and environment
- Agent Proxy (HTTPS 443)
- MCP Proxy (HTTPS 443)
- Gemini LLM Proxy (HTTPS 443)
- Network integration with VPCs

### 3. GenAI Provider VPC Perimeter
- Provider Project with Vertex AI enabled
- Gemini Enterprise Project
- Private connectivity to nonprod VPC

### 4. Security Features
- VPC Service Controls with perimeters
- VPC peering between nonprod and provider VPCs
- Workload Identity for pod authentication
- Private GKE cluster
- Firewall rules for internal communication

## Quick Start (Windows)

### 1. Prerequisites
```powershell
# Install Google Cloud SDK
# Download from: https://cloud.google.com/sdk/docs/install

# Install Terraform
# Download from: https://www.terraform.io/downloads

# Install kubectl
# Download from: https://kubernetes.io/docs/tasks/tools/
```

### 2. Authenticate
```powershell
gcloud auth login
gcloud auth application-default login
```

### 3. Configure
```powershell
cd gcp-deployment\terraform
Copy-Item terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your values
```

### 4. Deploy Infrastructure
```powershell
cd ..\scripts
.\deploy-infrastructure.ps1
```

### 5. Configure Cloud SQL PGVector
```powershell
# Connect to Cloud SQL (use output values from deployment)
gcloud sql connect INSTANCE_NAME --user=postgres --project=PROJECT_ID

# In PostgreSQL prompt:
# CREATE EXTENSION IF NOT EXISTS vector;
# \q
```

### 6. Get GKE Credentials
```powershell
gcloud container clusters get-credentials CLUSTER_NAME --region REGION --project PROJECT_ID
```

### 7. Deploy Kubernetes Resources
```powershell
.\deploy-kubernetes.ps1
```

### 8. Verify Deployment
```powershell
kubectl get all -n agentic-ai
kubectl logs -f deployment/fastmcp-server -n agentic-ai
```

## Quick Start (Linux/Mac)

Same steps as Windows, but use `.sh` scripts instead of `.ps1` scripts.

## Key Features

### Infrastructure
- ✅ Multi-project architecture with separation of concerns
- ✅ VPC Service Controls for data security
- ✅ Private GKE cluster with authorized networks
- ✅ Regional Cloud SQL with high availability
- ✅ Automated backups and point-in-time recovery
- ✅ Cloud NAT for private node internet access
- ✅ VPC peering for cross-project connectivity

### Kubernetes
- ✅ Separate namespace for isolation
- ✅ Workload Identity for secure GCP access
- ✅ Horizontal Pod Autoscaling (HPA)
- ✅ Resource requests and limits
- ✅ Liveness and readiness probes
- ✅ ConfigMaps for configuration
- ✅ Secrets for sensitive data

### Security
- ✅ VPC Service Controls
- ✅ Private endpoints
- ✅ Workload Identity (no service account keys)
- ✅ Binary Authorization enabled
- ✅ SSL required for Cloud SQL
- ✅ Secret Manager integration
- ✅ Network policies enabled

### Observability
- ✅ Cloud Logging integration
- ✅ Cloud Monitoring integration
- ✅ GKE metrics
- ✅ Cloud SQL insights
- ✅ Application logs

## What You Need to Provide

Before deployment, you need:

1. **GCP Organization ID** - From your GCP console
2. **Billing Account ID** - Active billing account
3. **Project IDs** - 5 globally unique project names:
   - Shared GKE Project
   - Consumer Project
   - Apigee Project
   - GenAI Provider Project
   - Gemini Enterprise Project

4. **Container Images** (for Kubernetes deployment):
   - FastMCP server image
   - Agent 1 image
   - Agent 2 image
   
   Push these to Google Container Registry (GCR) or Artifact Registry

5. **Knowledge Graph Data** - JSON files to upload to Cloud Storage

## Post-Deployment Tasks

After infrastructure deployment:

1. ✅ Configure PGVector extension in Cloud SQL
2. ✅ Build and push container images
3. ✅ Deploy Kubernetes resources
4. ✅ Upload knowledge graphs to Cloud Storage
5. ✅ Configure Apigee API proxies
6. ✅ Load embeddings data into Cloud SQL
7. ✅ Set up monitoring dashboards
8. ✅ Configure alerting policies
9. ✅ Test end-to-end connectivity

## Cost Estimate

Approximate monthly costs (us-central1 region):

- **GKE Cluster**: $150-300 (depending on node utilization)
- **Cloud SQL**: $200-400 (db-custom-4-16384)
- **Cloud Storage**: $10-50 (depending on data volume)
- **Networking**: $50-100 (data transfer, NAT gateway)
- **Apigee**: Varies based on API calls
- **Vertex AI**: Pay per use

**Total Estimate**: $500-1000/month for nonprod environment

## Cleanup

To destroy all resources:

```powershell
cd scripts
.\cleanup.ps1
```

⚠️ **WARNING**: This permanently deletes all resources and data!

## Support and Documentation

- **Terraform Documentation**: https://www.terraform.io/docs
- **GCP Documentation**: https://cloud.google.com/docs
- **GKE Documentation**: https://cloud.google.com/kubernetes-engine/docs
- **Apigee Documentation**: https://cloud.google.com/apigee/docs

## Next Steps

1. Review the [DEPLOYMENT_GUIDE.md](DEPLOYMENT_GUIDE.md) for detailed instructions
2. Customize `terraform.tfvars` with your organization values
3. Review and modify Kubernetes manifests for your application
4. Build your agent container images
5. Deploy infrastructure using provided scripts
6. Configure Apigee API proxies
7. Test connectivity and functionality

## Notes

- All Terraform modules are modular and reusable
- Scripts support both Windows (PowerShell) and Linux/Mac (Bash)
- Infrastructure follows GCP best practices
- Security follows zero-trust principles
- Resources are tagged for cost tracking
- Configuration uses variables for flexibility

## Troubleshooting

Common issues and solutions are documented in [DEPLOYMENT_GUIDE.md](DEPLOYMENT_GUIDE.md#troubleshooting)

For specific errors:
1. Check Terraform output for detailed error messages
2. Review Cloud Logging for runtime errors
3. Verify IAM permissions
4. Check quota limits
5. Consult GCP documentation

---

**Created**: February 2, 2026
**Author**: GitHub Copilot
**Version**: 1.0
