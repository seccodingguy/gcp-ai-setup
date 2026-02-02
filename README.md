# GCP Agentic AI Infrastructure Deployment

This directory contains Infrastructure as Code (IaC) scripts to deploy the Agentic AI architecture on Google Cloud Platform.

## Architecture Overview

The deployment creates:

### Phase 1 - Cardinal Nonprod VPC Perimeter
1. **Shared GKE Project**
   - GKE cluster with namespace for agents
   - Agent 1 and Agent 2 deployments
   - FastMCP server deployment

2. **Consumer Project**
   - Cloud SQL with PGVector extension (for embeddings)
   - Cloud Storage bucket (for knowledge graphs in JSON)

### Shared Apigee Project
- Apigee API Gateway
- Agent Proxy configuration
- MCP Proxy configuration
- Gemini LLM Proxy configuration

### GenAI Provider VPC Perimeter
- Provider Project with Gemini LLM access
- Gemini Enterprise Project with Gemini LLM Proxy

### Security
- VPC Service Controls (VPC Perimeters)
- Private connectivity between projects
- IAM roles and service accounts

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
