# Google Cloud Platform IAM Guide

## Identity and Access Management on GCP

---

## Overview

Google Cloud IAM lets you manage access control by defining who (identity) has what access (role) for which resource. GCP IAM follows the principle of least privilege and provides fine-grained access control.

---

## GCP IAM Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                    GCP RESOURCE HIERARCHY                        │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│                    ┌─────────────────┐                          │
│                    │  ORGANIZATION   │                          │
│                    │   (domain.com)  │                          │
│                    └────────┬────────┘                          │
│                             │                                    │
│              ┌──────────────┼──────────────┐                    │
│              │              │              │                    │
│              ▼              ▼              ▼                    │
│      ┌───────────┐  ┌───────────┐  ┌───────────┐               │
│      │  FOLDER   │  │  FOLDER   │  │  FOLDER   │               │
│      │(Dept: IT) │  │(Dept: HR) │  │(Dept: Fin)│               │
│      └─────┬─────┘  └─────┬─────┘  └─────┬─────┘               │
│            │              │              │                      │
│            ▼              ▼              ▼                      │
│      ┌───────────┐  ┌───────────┐  ┌───────────┐               │
│      │  PROJECT  │  │  PROJECT  │  │  PROJECT  │               │
│      │  (prod)   │  │  (dev)    │  │  (staging)│               │
│      └─────┬─────┘  └─────┬─────┘  └─────┬─────┘               │
│            │              │              │                      │
│            ▼              ▼              ▼                      │
│      ┌───────────────────────────────────────────┐             │
│      │              RESOURCES                     │             │
│      │  • Compute Engine    • Cloud Storage      │             │
│      │  • BigQuery          • Cloud SQL          │             │
│      │  • Cloud Functions   • GKE Clusters       │             │
│      └───────────────────────────────────────────┘             │
│                                                                  │
│  IAM POLICY INHERITANCE: Org → Folder → Project → Resource     │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

---

## Core Concepts

### 1. Members (Identities)

| Type | Format | Description |
|------|--------|-------------|
| Google Account | `user:email@gmail.com` | Individual user |
| Service Account | `serviceAccount:sa@project.iam.gserviceaccount.com` | Application identity |
| Google Group | `group:team@domain.com` | Collection of users |
| Cloud Identity Domain | `domain:domain.com` | All users in domain |
| allUsers | `allUsers` | Anyone (public) |
| allAuthenticatedUsers | `allAuthenticatedUsers` | Any Google account |

### 2. Roles

| Type | Description | Example |
|------|-------------|---------|
| **Basic** | Broad, legacy roles | Owner, Editor, Viewer |
| **Predefined** | Fine-grained, Google-managed | roles/storage.objectViewer |
| **Custom** | User-defined | projects/{id}/roles/customRole |

### 3. IAM Policy

```json
{
  "bindings": [
    {
      "role": "roles/storage.objectViewer",
      "members": [
        "user:john@example.com",
        "group:developers@example.com",
        "serviceAccount:app@project.iam.gserviceaccount.com"
      ],
      "condition": {
        "title": "expires_after_2024",
        "expression": "request.time < timestamp('2024-12-31T00:00:00Z')"
      }
    }
  ]
}
```

---

## Role Types

### Basic Roles (Not Recommended)

| Role | Permissions |
|------|-------------|
| `roles/viewer` | Read-only access |
| `roles/editor` | Read + write access |
| `roles/owner` | Full access + IAM management |

### Predefined Roles Examples

```
Compute Engine:
├── roles/compute.viewer         # Read-only
├── roles/compute.instanceAdmin  # Manage instances
└── roles/compute.networkAdmin   # Manage networking

Cloud Storage:
├── roles/storage.objectViewer   # Read objects
├── roles/storage.objectCreator  # Create objects
└── roles/storage.admin          # Full access

BigQuery:
├── roles/bigquery.dataViewer    # Read data
├── roles/bigquery.dataEditor    # Read + write data
└── roles/bigquery.admin         # Full access
```

### Custom Role

```yaml
title: "Limited Compute Operator"
description: "Can start/stop VMs but not delete"
stage: "GA"
includedPermissions:
  - compute.instances.get
  - compute.instances.list
  - compute.instances.start
  - compute.instances.stop
  - compute.instances.reset
```

---

## Service Accounts

### Types

| Type | Description |
|------|-------------|
| **User-managed** | Created by users, full control |
| **Default** | Auto-created for services (avoid using) |
| **Google-managed** | Internal, used by Google services |

### Create Service Account

```bash
# Create service account
gcloud iam service-accounts create my-service-account \
  --display-name="My Service Account" \
  --description="Used for application authentication"

# Grant role
gcloud projects add-iam-policy-binding my-project \
  --member="serviceAccount:my-service-account@my-project.iam.gserviceaccount.com" \
  --role="roles/storage.objectViewer"

# Create key (avoid if possible - use Workload Identity)
gcloud iam service-accounts keys create key.json \
  --iam-account=my-service-account@my-project.iam.gserviceaccount.com
```

### Service Account Impersonation

```bash
# Grant user permission to impersonate SA
gcloud iam service-accounts add-iam-policy-binding \
  my-service-account@my-project.iam.gserviceaccount.com \
  --member="user:john@example.com" \
  --role="roles/iam.serviceAccountTokenCreator"

# Use impersonation
gcloud auth print-access-token \
  --impersonate-service-account=my-service-account@my-project.iam.gserviceaccount.com
```

---

## Workload Identity Federation

### Federate with AWS

```yaml
# Create Workload Identity Pool
gcloud iam workload-identity-pools create aws-pool \
  --location="global" \
  --display-name="AWS Pool"

# Create Provider
gcloud iam workload-identity-pools providers create-aws aws-provider \
  --location="global" \
  --workload-identity-pool="aws-pool" \
  --account-id="123456789012"  # AWS Account ID

# Grant access
gcloud iam service-accounts add-iam-policy-binding \
  my-sa@my-project.iam.gserviceaccount.com \
  --role="roles/iam.workloadIdentityUser" \
  --member="principalSet://iam.googleapis.com/projects/PROJECT_NUM/locations/global/workloadIdentityPools/aws-pool/attribute.aws_role/arn:aws:sts::123456789012:assumed-role/MyRole"
```

### Federate with Azure AD

```yaml
# Create Provider for Azure
gcloud iam workload-identity-pools providers create-oidc azure-provider \
  --location="global" \
  --workload-identity-pool="azure-pool" \
  --issuer-uri="https://sts.windows.net/{AZURE_TENANT_ID}/" \
  --attribute-mapping="google.subject=assertion.sub,attribute.tid=assertion.tid"
```

---

## Organization Policies

### Common Constraints

```bash
# Disable service account key creation
gcloud resource-manager org-policies enable-enforce \
  constraints/iam.disableServiceAccountKeyCreation \
  --organization=ORGANIZATION_ID

# Restrict VM external IPs
gcloud resource-manager org-policies set-policy policy.yaml \
  --organization=ORGANIZATION_ID

# policy.yaml:
constraint: constraints/compute.vmExternalIpAccess
listPolicy:
  deniedValues:
    - all
```

### Domain Restriction

```yaml
constraint: constraints/iam.allowedPolicyMemberDomains
listPolicy:
  allowedValues:
    - C0xxxxxxx  # Cloud Identity customer ID
```

---

## VPC Service Controls

### Service Perimeter

```
┌─────────────────────────────────────────────────┐
│           VPC SERVICE PERIMETER                  │
│                                                  │
│  ┌─────────────┐      ┌─────────────┐          │
│  │  Project A  │      │  Project B  │          │
│  │             │◄────►│             │          │
│  │  BigQuery   │      │  Storage    │          │
│  └─────────────┘      └─────────────┘          │
│                                                  │
│  ✓ Internal access allowed                      │
│  ✗ External access blocked                      │
│                                                  │
└─────────────────────────────────────────────────┘
         │
         │ Access Context Manager
         │ (IP ranges, device trust)
         │
         ▼
    [Authorized Users]
```

---

## CLI Quick Reference

```bash
# IAM Policy
gcloud projects get-iam-policy PROJECT_ID
gcloud projects set-iam-policy PROJECT_ID policy.json
gcloud projects add-iam-policy-binding PROJECT_ID \
  --member="user:john@example.com" \
  --role="roles/viewer"

# Service Accounts
gcloud iam service-accounts list
gcloud iam service-accounts create NAME --display-name="DISPLAY_NAME"
gcloud iam service-accounts delete SA_EMAIL
gcloud iam service-accounts keys list --iam-account=SA_EMAIL

# Roles
gcloud iam roles list
gcloud iam roles describe roles/storage.objectViewer
gcloud iam roles create ROLE_ID --project=PROJECT_ID --file=role.yaml

# Workload Identity
gcloud iam workload-identity-pools list --location=global
gcloud iam workload-identity-pools providers list \
  --workload-identity-pool=POOL_ID --location=global

# Test Permissions
gcloud projects test-iam-permissions PROJECT_ID \
  --permissions="storage.objects.get,storage.objects.list"
```

---

## Security Best Practices

1. **Avoid Basic Roles** - Use predefined or custom roles
2. **Use Groups** - Assign roles to groups, not individuals
3. **Prefer Workload Identity** - Avoid service account keys
4. **Enable Organization Policies** - Enforce security constraints
5. **Use VPC Service Controls** - Protect sensitive data
6. **Regular IAM Audits** - Review permissions periodically
7. **Enable Cloud Audit Logs** - Monitor access

---

## Audit Logging

```bash
# View IAM-related audit logs
gcloud logging read 'logName="projects/PROJECT_ID/logs/cloudaudit.googleapis.com%2Factivity" AND protoPayload.serviceName="iam.googleapis.com"' --limit=10
```

---

*GCP IAM Documentation - Multi-Cloud IAM Lab*
