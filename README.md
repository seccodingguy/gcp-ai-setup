# GCP Agentic AI Infrastructure Deployment

This directory contains Infrastructure as Code (IaC) scripts to deploy the Agentic AI architecture on Google Cloud Platform.

## Architecture Overview

This is the **Phase 1** architecture for the Accenture AI SDLC Solution, designed to accelerate product development for Isotrac in a non-production environment.

### Key Decisions from 1/13/25 SRB Follow-Up Meeting

- **MCP Server**: Uses FastMCP and is hosted on GKE until Cloud Run is ready
- **Agents**: Developed using Agent Development Kit and hosted on GKE until Agent Engine is evaluated
- **Embeddings**: Stored in CloudSQL with PGVector
- **Knowledge Graphs**: Stored in JSON files on Cloud Storage until standard knowledge graph storage is defined
- **Apigee**: Proxies all Agents, MCP Servers, and LLMs
- **LLM Access**: Gemini Pro via Vertex AI in Provider Project
- **Data Usage**: Cardinal Health software development-related data and information
- **API Calls**: Follow Cardinal's patterns for approved SaaS solutions

The deployment creates:

### Phase 1 - Cardinal Nonprod VPC Perimeter
1. **Shared GKE Project**
   - GKE cluster with dedicated namespace
   - Agent 1 on GKE (built with Agent Development Kit)
   - Agent 2 on GKE (built with Agent Development Kit)
   - FastMCP server on GKE
   - Internal communication via TCP 443/8080/80

2. **Consumer Project**
   - Cloud SQL with PGVector extension (for embeddings storage)
   - Cloud Storage bucket (for knowledge graphs in JSON format)
   - Accessible via TCP 443/8080/80

### Shared Apigee Project
- Apigee API Gateway with HTTPS 443
- Agent Proxy (routes requests to agents)
- MCP Proxy (routes requests to MCP server)
- Gemini LLM Proxy (routes requests to Vertex AI)
- All external access via HTTPS 443

### GenAI Provider VPC Perimeter
- Provider Project with Gemini LLM (Vertex AI)
- Gemini Enterprise Project with Gemini LLM Proxy
- Direct Vertex AI Gemini access
- Gemini Pro model access

### Integration Points
- User/IDE/GitHub Copilot connects via HTTPS 443
- GitHub CAH Repos integration
- Direct Vertex AI for LLM access

### Security
- VPC Service Controls (VPC Perimeters)
- Private connectivity between projects
- IAM roles and service accounts
- All external traffic via HTTPS 443
- Internal communication via TCP 443/8080/80

## Prerequisites

1. **Google Cloud SDK** installed and configured
2. **Terraform** v1.5+ installed
3. **kubectl** installed
4. GCP Organization access with appropriate permissions
5. Billing account configured

## Required GCP APIs

The following APIs must be enabled:
- Compute Engine API
- Kubernetes Engine API
- Cloud SQL Admin API
- Cloud Storage API
- VPC Access API
- Service Networking API
- Cloud Resource Manager API
- IAM API
- Access Context Manager API (for VPC Service Controls)
- Apigee API
- Vertex AI API

## Directory Structure

```
gcp-deployment/
├── terraform/
│   ├── main.tf                    # Main configuration
│   ├── variables.tf               # Input variables
│   ├── outputs.tf                 # Output values
│   ├── providers.tf               # Provider configuration
│   ├── modules/
│   │   ├── vpc/                   # VPC and networking
│   │   ├── gke/                   # GKE cluster
│   │   ├── cloudsql/              # Cloud SQL with PGVector
│   │   ├── storage/               # Cloud Storage buckets
│   │   ├── apigee/                # Apigee configuration
│   │   ├── vpc-sc/                # VPC Service Controls
│   │   └── iam/                   # IAM roles and policies
│   └── terraform.tfvars.example   # Example variables
├── kubernetes/
│   ├── namespaces/                # K8s namespace configs
│   ├── agents/                    # Agent deployments
│   ├── mcp-server/                # FastMCP server deployment
│   └── services/                  # K8s services
├── scripts/
│   ├── setup-gcp-projects.sh      # Initial GCP project setup
│   ├── deploy-infrastructure.sh   # Main deployment script
│   ├── deploy-kubernetes.sh       # K8s deployment script
│   └── cleanup.sh                 # Cleanup script
└── README.md                       # This file
```

## Deployment Steps

### 1. Configure Variables

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your values
```

### 2. Initialize Terraform

```bash
terraform init
```

### 3. Review Deployment Plan

```bash
terraform plan
```

### 4. Deploy Infrastructure

```bash
terraform apply
```

### 5. Deploy Kubernetes Resources

```bash
cd ../scripts
./deploy-kubernetes.sh
```

## Configuration

Key variables to configure in `terraform.tfvars`:

- `organization_id`: Your GCP Organization ID
- `billing_account`: Billing account ID
- `region`: Primary GCP region (default: us-central1)
- `project_prefix`: Prefix for project names
- `gke_cluster_name`: Name for the GKE cluster
- `cloudsql_instance_name`: Cloud SQL instance name

## Post-Deployment

After deployment:

1. Configure Apigee API proxies
2. Deploy agent applications to GKE
3. Configure knowledge graph data in Cloud Storage
4. Load embeddings into Cloud SQL/PGVector
5. Test connectivity between components

## Cleanup

To destroy all resources:

```bash
cd terraform
terraform destroy
```

**Warning:** This will delete all resources including data stores!

## Support

For issues or questions, refer to the main project documentation.
