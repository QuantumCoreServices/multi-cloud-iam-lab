# Cross-Cloud Identity Federation

## Unified Identity Across AWS, Azure, and GCP

---

## Overview

Cross-cloud federation enables users and workloads to authenticate across multiple cloud providers using a single identity source. This eliminates credential sprawl and simplifies access management.

---

## Federation Architecture

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                    CROSS-CLOUD FEDERATION ARCHITECTURE                       │
└─────────────────────────────────────────────────────────────────────────────┘

                         ┌─────────────────────────┐
                         │     AZURE ENTRA ID      │
                         │   (Central Identity)    │
                         │                         │
                         │  • Users & Groups       │
                         │  • MFA & Conditional    │
                         │    Access               │
                         │  • App Registrations    │
                         └────────────┬────────────┘
                                      │
              ┌───────────────────────┼───────────────────────┐
              │                       │                       │
              │ SAML 2.0 / OIDC       │ OIDC                 │ OIDC
              │                       │                       │
              ▼                       ▼                       ▼
    ┌─────────────────┐     ┌─────────────────┐     ┌─────────────────┐
    │      AWS        │     │     AZURE       │     │      GCP        │
    │                 │     │                 │     │                 │
    │ ┌─────────────┐ │     │ ┌─────────────┐ │     │ ┌─────────────┐ │
    │ │    OIDC     │ │     │ │   Native    │ │     │ │  Workload   │ │
    │ │  Provider   │ │     │ │   Auth      │ │     │ │  Identity   │ │
    │ └──────┬──────┘ │     │ └─────────────┘ │     │ └──────┬──────┘ │
    │        │        │     │                 │     │        │        │
    │        ▼        │     │                 │     │        ▼        │
    │ ┌─────────────┐ │     │                 │     │ ┌─────────────┐ │
    │ │  IAM Roles  │ │     │                 │     │ │  IAM Roles  │ │
    │ │             │ │     │                 │     │ │             │ │
    │ │ AssumeRole  │ │     │                 │     │ │ impersonate │ │
    │ │ WithWebId   │ │     │                 │     │ │ SA          │ │
    │ └─────────────┘ │     │                 │     │ └─────────────┘ │
    │                 │     │                 │     │                 │
    │ Resources:      │     │ Resources:      │     │ Resources:      │
    │ • S3            │     │ • Storage       │     │ • GCS           │
    │ • EC2           │     │ • VMs           │     │ • Compute       │
    │ • Lambda        │     │ • Functions     │     │ • Functions     │
    └─────────────────┘     └─────────────────┘     └─────────────────┘
```

---

## Use Cases

### 1. User Federation (SSO)
- Users sign in once with Azure AD
- Access AWS Console, Azure Portal, GCP Console
- Single MFA enforcement point

### 2. Workload Identity Federation
- Applications authenticate without storing credentials
- CI/CD pipelines access multi-cloud resources
- Kubernetes workloads access cloud services

### 3. Service-to-Service
- Application in AWS accesses GCP BigQuery
- Azure Function accesses AWS S3
- Cross-cloud data pipelines

---

## Implementation: Azure AD as Central IdP

### Step 1: Configure Azure AD App Registration

```bash
# Create App Registration for AWS
az ad app create \
  --display-name "AWS-Federation" \
  --identifier-uris "https://signin.aws.amazon.com/saml" \
  --reply-urls "https://signin.aws.amazon.com/saml"

# Create App Registration for GCP
az ad app create \
  --display-name "GCP-Federation" \
  --identifier-uris "https://www.googleapis.com/auth/cloud-platform"
```

### Step 2: Configure AWS OIDC Provider

```hcl
# terraform/aws/federation.tf

# Get Azure AD OpenID Configuration
data "http" "azure_openid_config" {
  url = "https://login.microsoftonline.com/${var.azure_tenant_id}/v2.0/.well-known/openid-configuration"
}

# Create OIDC Provider
resource "aws_iam_openid_connect_provider" "azure_ad" {
  url             = "https://sts.windows.net/${var.azure_tenant_id}/"
  client_id_list  = [var.azure_app_client_id]
  thumbprint_list = [var.azure_ad_thumbprint]

  tags = {
    Name = "AzureAD-OIDC-Provider"
  }
}

# Create Role for Azure AD Users
resource "aws_iam_role" "azure_ad_federated" {
  name = "AzureAD-Federated-Role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Federated = aws_iam_openid_connect_provider.azure_ad.arn
        }
        Action = "sts:AssumeRoleWithWebIdentity"
        Condition = {
          StringEquals = {
            "sts.windows.net/${var.azure_tenant_id}/:aud" = var.azure_app_client_id
          }
        }
      }
    ]
  })
}

# Attach Policy
resource "aws_iam_role_policy_attachment" "azure_ad_policy" {
  role       = aws_iam_role.azure_ad_federated.name
  policy_arn = "arn:aws:iam::aws:policy/ReadOnlyAccess"
}
```

### Step 3: Configure GCP Workload Identity Federation

```hcl
# terraform/gcp/federation.tf

# Create Workload Identity Pool
resource "google_iam_workload_identity_pool" "azure_pool" {
  provider                  = google-beta
  workload_identity_pool_id = "azure-identity-pool"
  display_name              = "Azure AD Pool"
  description               = "Federation with Azure AD"
}

# Create OIDC Provider
resource "google_iam_workload_identity_pool_provider" "azure_provider" {
  provider                           = google-beta
  workload_identity_pool_id          = google_iam_workload_identity_pool.azure_pool.workload_identity_pool_id
  workload_identity_pool_provider_id = "azure-ad-provider"
  display_name                       = "Azure AD Provider"

  oidc {
    issuer_uri = "https://sts.windows.net/${var.azure_tenant_id}/"
  }

  attribute_mapping = {
    "google.subject"       = "assertion.sub"
    "attribute.tid"        = "assertion.tid"
    "attribute.email"      = "assertion.email"
    "attribute.groups"     = "assertion.groups"
  }

  attribute_condition = "assertion.tid == '${var.azure_tenant_id}'"
}

# Grant Service Account Impersonation
resource "google_service_account_iam_binding" "azure_sa_binding" {
  service_account_id = google_service_account.azure_federated.name
  role               = "roles/iam.workloadIdentityUser"

  members = [
    "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.azure_pool.name}/*"
  ]
}
```

---

## CI/CD Pipeline Federation

### GitHub Actions to AWS (OIDC)

```yaml
# .github/workflows/deploy-aws.yml
name: Deploy to AWS

on:
  push:
    branches: [main]

permissions:
  id-token: write
  contents: read

jobs:
  deploy:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - name: Configure AWS Credentials
        uses: aws-actions/configure-aws-credentials@v4
        with:
          role-to-assume: arn:aws:iam::123456789012:role/GitHubActionsRole
          aws-region: us-east-1

      - name: Deploy
        run: aws s3 sync ./dist s3://my-bucket/
```

### GitHub Actions to GCP (Workload Identity)

```yaml
# .github/workflows/deploy-gcp.yml
name: Deploy to GCP

on:
  push:
    branches: [main]

permissions:
  id-token: write
  contents: read

jobs:
  deploy:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - name: Authenticate to GCP
        uses: google-github-actions/auth@v2
        with:
          workload_identity_provider: 'projects/123456789/locations/global/workloadIdentityPools/github-pool/providers/github-provider'
          service_account: 'github-actions@my-project.iam.gserviceaccount.com'

      - name: Deploy to Cloud Run
        run: |
          gcloud run deploy my-service --source .
```

### GitHub Actions to Azure (OIDC)

```yaml
# .github/workflows/deploy-azure.yml
name: Deploy to Azure

on:
  push:
    branches: [main]

permissions:
  id-token: write
  contents: read

jobs:
  deploy:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - name: Azure Login
        uses: azure/login@v1
        with:
          client-id: ${{ secrets.AZURE_CLIENT_ID }}
          tenant-id: ${{ secrets.AZURE_TENANT_ID }}
          subscription-id: ${{ secrets.AZURE_SUBSCRIPTION_ID }}

      - name: Deploy to Azure
        run: |
          az webapp deploy --name my-app --resource-group my-rg --src-path ./app.zip
```

---

## Cross-Cloud Access Pattern

### Application in AWS Accessing GCP

```python
# Python example: AWS Lambda accessing GCP BigQuery

import boto3
import google.auth
from google.auth import impersonated_credentials
from google.cloud import bigquery

def get_gcp_credentials():
    """
    Use AWS credentials to get GCP credentials via Workload Identity
    """
    # Get AWS credentials
    session = boto3.Session()
    aws_credentials = session.get_credentials()

    # Exchange for GCP token
    # This uses the Workload Identity Federation configured between AWS and GCP
    credentials, project = google.auth.default(
        scopes=['https://www.googleapis.com/auth/cloud-platform']
    )

    return credentials

def query_bigquery():
    credentials = get_gcp_credentials()
    client = bigquery.Client(credentials=credentials, project='my-gcp-project')

    query = "SELECT * FROM `dataset.table` LIMIT 10"
    results = client.query(query)

    return list(results)
```

---

## Security Best Practices

### 1. Token Lifetime
```yaml
# Short-lived tokens (1 hour default)
# Configure in Azure AD App Registration
accessTokenAcceptedVersion: 2
optionalClaims:
  accessToken:
    - name: "exp"
      additionalProperties:
        - "3600"  # 1 hour
```

### 2. Condition-Based Access
```json
// AWS: Restrict to specific Azure AD groups
{
  "Condition": {
    "StringEquals": {
      "sts.windows.net/${TENANT_ID}/:groups": "aws-admin-group-id"
    }
  }
}
```

### 3. Audit All Cross-Cloud Access
```bash
# AWS CloudTrail
aws cloudtrail lookup-events \
  --lookup-attributes AttributeKey=EventName,AttributeValue=AssumeRoleWithWebIdentity

# GCP Audit Logs
gcloud logging read 'protoPayload.methodName="google.iam.credentials.v1.IAMCredentials.GenerateAccessToken"'

# Azure Sign-in Logs
az monitor activity-log list --resource-group myRG
```

---

## Troubleshooting

### Common Issues

| Issue | Cause | Solution |
|-------|-------|----------|
| Token validation failed | Clock skew | Sync system time |
| Audience mismatch | Wrong client ID | Verify app registration |
| Thumbprint invalid | Certificate rotated | Update thumbprint |
| Attribute mapping error | Missing claims | Check token claims |

### Debug Token Claims

```bash
# Decode JWT token
echo $TOKEN | cut -d'.' -f2 | base64 -d | jq .
```

---

*Cross-Cloud Federation Documentation - Multi-Cloud IAM Lab*
