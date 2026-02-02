# Integration Guide - Phase 1 Agentic AI

## Overview

This guide covers the integration points for the Phase 1 Agentic AI SDLC Solution as defined in the 1/13/25 SRB Follow-Up Meeting.

## Vertex AI Integration

### What is Vertex AI?

Vertex AI is Google Cloud's unified AI platform that provides access to Gemini Pro LLM capabilities. In Phase 1, all LLM calls are routed through Apigee to Vertex AI in the GenAI Provider Project.

### Configuration

#### 1. Vertex AI API Setup

Ensure Vertex AI API is enabled in the Provider Project:
```bash
# Enable Vertex AI API
gcloud services enable aiplatform.googleapis.com \
  --project=GENAI_PROVIDER_PROJECT_ID
```

#### 2. Apigee LLM Proxy Configuration

The Apigee LLM Proxy routes requests to Vertex AI:

1. Navigate to Apigee Console
2. Create/update the LLM Proxy API
3. Configure backend target to Vertex AI endpoint
4. Set authentication using service account credentials

**Example Apigee Policy:**
```xml
<TargetEndpoint name="VertexAI">
  <HTTPTargetConnection>
    <URL>https://us-central1-aiplatform.googleapis.com/v1/projects/GENAI_PROVIDER_PROJECT_ID/locations/us-central1/publishers/google/models/gemini-pro:generateContent</URL>
    <Authentication>
      <GoogleAccessToken>
        <Scopes>
          <Scope>https://www.googleapis.com/auth/cloud-platform</Scope>
        </Scopes>
      </GoogleAccessToken>
    </Authentication>
  </HTTPTargetConnection>
</TargetEndpoint>
```

#### 3. Agent Configuration

Agents access Gemini Pro via Apigee LLM Proxy:

```yaml
# In agent deployment
env:
- name: LLM_ENDPOINT
  value: "https://apigee.cardinalhealth.com/llm-proxy"
- name: LLM_MODEL
  value: "gemini-pro"
- name: LLM_PROVIDER
  value: "vertex-ai"
- name: VERTEX_AI_PROJECT
  value: "GENAI_PROVIDER_PROJECT_ID"
- name: VERTEX_AI_LOCATION
  value: "us-central1"
```

### Testing Vertex AI Connection

```bash
# Test LLM proxy connectivity
curl -X POST https://APIGEE_ENDPOINT/llm-proxy \
  -H "Content-Type: application/json" \
  -d '{
    "contents": [{
      "role": "user",
      "parts": [{"text": "Hello"}]
    }]
  }'
```

## GitHub CAH Repos Integration

### Overview

The Phase 1 architecture integrates with Cardinal Health's GitHub repositories to:
- Access Cardinal Health software development data
- Pull code for analysis
- Store generated code and documentation
- Maintain version control

### Connection Architecture

```
User/IDE/GitHub Copilot (HTTPS 443)
    ↓
Apigee Agent Proxy
    ↓
Agent 1 / Agent 2 (on GKE)
    ↓
GitHub CAH Repos (via GitHub API)
```

### Configuration

#### 1. GitHub Personal Access Token (PAT)

Create a PAT with appropriate permissions:

```bash
# Store PAT in Secret Manager
gcloud secrets create github-pat \
  --data-file=pat.txt \
  --project=CONSUMER_PROJECT_ID

# Grant access to service accounts
gcloud secrets add-iam-policy-binding github-pat \
  --member="serviceAccount:agentic-ai-agent-sa@PROJECT_ID.iam.gserviceaccount.com" \
  --role="roles/secretmanager.secretAccessor"
```

#### 2. Update Agent Deployments

Add GitHub configuration to agents:

```yaml
# Add to agent deployment env vars
- name: GITHUB_ENABLED
  value: "true"
- name: GITHUB_ORG
  value: "cardinalhealth"
- name: GITHUB_API_URL
  value: "https://api.github.com"
- name: GITHUB_PAT
  valueFrom:
    secretKeyRef:
      name: github-credentials
      key: pat
```

#### 3. Create Kubernetes Secret

```bash
# Create secret from Secret Manager
kubectl create secret generic github-credentials \
  --from-literal=pat=YOUR_GITHUB_PAT \
  -n agentic-ai
```

### GitHub API Usage

Agents can access GitHub CAH Repos for:

**1. Code Retrieval:**
```python
import os
import requests

github_token = os.environ['GITHUB_PAT']
headers = {'Authorization': f'token {github_token}'}

# Get repository contents
response = requests.get(
    'https://api.github.com/repos/cardinalhealth/repo-name/contents/path',
    headers=headers
)
```

**2. Code Analysis:**
```python
# Analyze code for documentation generation
# Pull requirements, user stories, etc.
```

**3. Code Generation:**
```python
# Create pull requests with generated code
# Update documentation
```

### Cardinal's Patterns for SaaS Integration

As noted in the architecture decisions, API calls to Cardinal Health approved SaaS solutions follow Cardinal's patterns:

#### Authentication Pattern
- Use service accounts with Workload Identity
- Store credentials in Secret Manager
- Rotate credentials regularly
- Audit all access

#### API Gateway Pattern
- All external calls go through Apigee
- Implement rate limiting
- Log all requests
- Apply security policies

#### Data Handling Pattern
- Ensure data is Cardinal Health software development-related only
- No PHI or PII in logs
- Encrypt data in transit and at rest
- Follow Cardinal's data classification

## Agent Development Kit Integration

### Overview

Agents are built using the **Agent Development Kit**, which provides:
- Standardized agent framework
- MCP integration capabilities
- LLM interaction patterns
- Testing and debugging tools

### Setting Up Agent Development Kit

#### 1. Installation

```bash
# Install Agent Development Kit
pip install agent-development-kit

# Or if provided by Cardinal Health
git clone https://github.com/cardinalhealth/agent-development-kit
cd agent-development-kit
pip install -e .
```

#### 2. Creating an Agent

```python
from agent_development_kit import Agent, MCPClient

class MyAgent(Agent):
    def __init__(self):
        super().__init__(name="agent-1")
        self.mcp_client = MCPClient(url="http://fastmcp-service:8080")
        
    async def process_request(self, request):
        # Agent logic here
        context = await self.mcp_client.get_context(request)
        response = await self.llm.generate(context)
        return response

# Run agent
if __name__ == "__main__":
    agent = MyAgent()
    agent.run(port=8000)
```

#### 3. Containerizing the Agent

```dockerfile
FROM python:3.11-slim

WORKDIR /app

# Install Agent Development Kit
COPY requirements.txt .
RUN pip install -r requirements.txt

# Copy agent code
COPY agent.py .

# Run agent
CMD ["python", "agent.py"]
```

#### 4. Building and Pushing

```bash
# Build agent image
docker build -t gcr.io/PROJECT_ID/agent-1:latest .

# Push to GCR
docker push gcr.io/PROJECT_ID/agent-1:latest
```

## FastMCP Integration

### Overview

FastMCP is the Model Context Protocol server that manages:
- Context retrieval from embeddings (CloudSQL PGVector)
- Knowledge graph access (GCS JSON files)
- State management
- Task delegation

### FastMCP Configuration

#### 1. Environment Variables

FastMCP server requires:

```yaml
env:
- name: DB_HOST
  value: "CLOUDSQL_PRIVATE_IP"
- name: DB_PORT
  value: "5432"
- name: DB_NAME
  value: "embeddings"
- name: GCS_BUCKET
  value: "knowledge-graph-bucket"
- name: PORT
  value: "8080"
```

#### 2. Connecting Agents to FastMCP

Agents connect via HTTP:

```python
import aiohttp

async def call_mcp(tool_name, params):
    async with aiohttp.ClientSession() as session:
        async with session.post(
            'http://fastmcp-service:8080/tools/call',
            json={
                'tool': tool_name,
                'params': params
            }
        ) as response:
            return await response.json()

# Use MCP tools
result = await call_mcp('retrieve_embeddings', {
    'query': 'user requirements',
    'top_k': 5
})
```

## Data Flow

### End-to-End Request Flow

1. **User Request** → GitHub Copilot/IDE (HTTPS 443)
2. **Apigee Agent Proxy** → Routes to appropriate agent (HTTPS 443)
3. **Agent (GKE)** → Processes request using Agent Development Kit
4. **FastMCP (GKE)** → Retrieves context via TCP 8080
5. **CloudSQL PGVector** → Provides embeddings via TCP 443/8080/80
6. **GCS** → Provides knowledge graphs via TCP 443/8080/80
7. **Apigee LLM Proxy** → Routes to Vertex AI (HTTPS 443)
8. **Vertex AI** → Returns Gemini Pro response
9. **Response Path** → Back through Apigee to user (HTTPS 443)

### Data Storage

**Embeddings (CloudSQL PGVector):**
```sql
-- Example embeddings table
CREATE TABLE embeddings (
    id SERIAL PRIMARY KEY,
    content TEXT,
    embedding VECTOR(768),
    metadata JSONB,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Enable PGVector
CREATE EXTENSION IF NOT EXISTS vector;

-- Query embeddings
SELECT content, metadata
FROM embeddings
ORDER BY embedding <-> '[0.1, 0.2, ...]'::vector
LIMIT 5;
```

**Knowledge Graphs (GCS JSON):**
```json
{
  "nodes": [
    {
      "id": "requirement-1",
      "type": "requirement",
      "content": "User story...",
      "metadata": {}
    }
  ],
  "edges": [
    {
      "source": "requirement-1",
      "target": "code-module-1",
      "relationship": "implemented-by"
    }
  ]
}
```

## Monitoring Integration Points

### 1. Apigee Analytics

Monitor API traffic through Apigee console:
- Request volume by proxy (Agent, MCP, LLM)
- Response times
- Error rates
- Traffic patterns

### 2. Cloud Logging

View integration logs:

```bash
# Agent logs
gcloud logging read "resource.type=k8s_container AND labels.app=agent-1" \
  --limit 50 --format json

# MCP logs
gcloud logging read "resource.type=k8s_container AND labels.app=fastmcp-server" \
  --limit 50 --format json

# Vertex AI integration logs (via Apigee)
gcloud logging read "resource.type=apigee AND jsonPayload.proxy=llm-proxy" \
  --limit 50 --format json
```

### 3. Cloud Monitoring Dashboards

Create dashboards for:
- Vertex AI API call volume and latency
- GitHub API rate limit usage
- Agent processing times
- MCP context retrieval performance
- End-to-end request latency

## Security Considerations

### 1. Credential Management

- ✅ Store all credentials in Secret Manager
- ✅ Use Workload Identity (no service account keys)
- ✅ Rotate credentials every 90 days
- ✅ Audit credential access

### 2. Network Security

- ✅ All external traffic via HTTPS 443
- ✅ Internal traffic via VPC
- ✅ VPC Service Controls enabled
- ✅ Private GKE cluster

### 3. Data Security

- ✅ Cardinal Health software development data only
- ✅ No PHI/PII in embeddings or knowledge graphs
- ✅ Encryption at rest and in transit
- ✅ Audit logging enabled

### 4. API Security

- ✅ Rate limiting via Apigee
- ✅ Authentication required for all endpoints
- ✅ Follow Cardinal's SaaS patterns
- ✅ OAuth 2.0 where applicable

## Troubleshooting

### Vertex AI Connection Issues

**Problem:** LLM proxy returns 401 Unauthorized
**Solution:** 
- Verify service account has Vertex AI User role
- Check Apigee authentication configuration
- Ensure Vertex AI API is enabled in Provider Project

### GitHub Integration Issues

**Problem:** 403 Forbidden when accessing repos
**Solution:**
- Verify PAT has correct permissions
- Check organization access
- Ensure PAT is not expired

### Agent Development Kit Issues

**Problem:** Agent fails to start
**Solution:**
- Check Agent Development Kit version
- Verify all dependencies installed
- Review agent logs for errors

## Next Steps

1. Enable Vertex AI API in Provider Project
2. Set up GitHub PAT with appropriate permissions
3. Deploy agents built with Agent Development Kit
4. Configure Apigee proxies for all integration points
5. Test end-to-end data flow
6. Set up monitoring and alerting
7. Document agent-specific integration patterns

## Support

For issues related to:
- **Vertex AI**: Contact GCP Support or check Vertex AI documentation
- **GitHub Access**: Contact Cardinal Health GitHub Admins
- **Agent Development Kit**: Refer to internal documentation
- **GCP Infrastructure**: Use deployment guides in this repository
