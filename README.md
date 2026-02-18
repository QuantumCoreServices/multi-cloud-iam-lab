# Multi-Cloud IAM Security Lab

## Enterprise Identity & Access Management Across AWS, Azure, and GCP

---

## Overview

This project demonstrates a comprehensive multi-cloud Identity and Access Management (IAM) implementation across the three major cloud providers. It showcases enterprise-grade security practices, cross-cloud federation, and infrastructure-as-code automation.

### Key Technologies

| Category | Technologies |
|----------|-------------|
| **Cloud Platforms** | AWS, Microsoft Azure, Google Cloud Platform |
| **Identity** | AWS IAM, Azure Entra ID, GCP IAM, Workload Identity Federation |
| **Infrastructure as Code** | Terraform, AWS CloudFormation, Azure Bicep |
| **Security** | OIDC Federation, SAML 2.0, Zero Trust Architecture |
| **Automation** | Python, Bash, PowerShell, Cloud SDKs |

---

## Architecture

```
┌─────────────────────────────────────────────────────────────────────────────────┐
│                        MULTI-CLOUD IAM ARCHITECTURE                             │
└─────────────────────────────────────────────────────────────────────────────────┘

                              ┌───────────────────┐
                              │   IDENTITY HUB    │
                              │  (Azure Entra ID) │
                              │    Primary IdP    │
                              └─────────┬─────────┘
                                        │
                    ┌───────────────────┼───────────────────┐
                    │                   │                   │
                    ▼                   ▼                   ▼
          ┌─────────────────┐ ┌─────────────────┐ ┌─────────────────┐
          │      AWS        │ │     AZURE       │ │      GCP        │
          │                 │ │                 │ │                 │
          │ ┌─────────────┐ │ │ ┌─────────────┐ │ │ ┌─────────────┐ │
          │ │  IAM Roles  │ │ │ │   Entra ID  │ │ │ │  IAM Roles  │ │
          │ │  & Policies │ │ │ │    Roles    │ │ │ │  & Policies │ │
          │ └─────────────┘ │ │ └─────────────┘ │ │ └─────────────┘ │
          │                 │ │                 │ │                 │
          │ ┌─────────────┐ │ │ ┌─────────────┐ │ │ ┌─────────────┐ │
          │ │    OIDC     │ │ │ │ Conditional │ │ │ │  Workload   │ │
          │ │  Provider   │ │ │ │   Access    │ │ │ │  Identity   │ │
          │ └─────────────┘ │ │ └─────────────┘ │ │ └─────────────┘ │
          │                 │ │                 │ │                 │
          │ ┌─────────────┐ │ │ ┌─────────────┐ │ │ ┌─────────────┐ │
          │ │Organizations│ │ │ │ Management  │ │ │ │Organization │ │
          │ │   & SCPs    │ │ │ │   Groups    │ │ │ │  & Folders  │ │
          │ └─────────────┘ │ │ └─────────────┘ │ │ └─────────────┘ │
          │                 │ │                 │ │                 │
          └─────────────────┘ └─────────────────┘ └─────────────────┘
                    │                   │                   │
                    └───────────────────┼───────────────────┘
                                        │
                              ┌─────────▼─────────┐
                              │  CROSS-CLOUD      │
                              │  WORKLOADS        │
                              │  (Federated Auth) │
                              └───────────────────┘
```

---

## Project Structure

```
multi-cloud-iam-lab/
├── README.md
├── docs/
│   ├── AWS_IAM_Guide.md
│   ├── Azure_IAM_Guide.md
│   ├── GCP_IAM_Guide.md
│   ├── Cross_Cloud_Federation.md
│   └── Security_Best_Practices.md
├── terraform/
│   ├── aws/
│   │   ├── main.tf
│   │   ├── iam.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   ├── azure/
│   │   ├── main.tf
│   │   ├── entra_id.tf
│   │   └── variables.tf
│   └── gcp/
│       ├── main.tf
│       ├── iam.tf
│       └── variables.tf
├── scripts/
│   ├── aws/
│   ├── azure/
│   └── gcp/
└── diagrams/
    └── architecture.png
```

---

## Lab Modules

### Module 1: AWS IAM
- IAM Users, Groups, and Roles
- Identity-based vs Resource-based Policies
- AWS Organizations & Service Control Policies (SCPs)
- Cross-account access patterns
- OIDC Identity Provider configuration

### Module 2: Azure Entra ID
- Users, Groups, and Administrative Units
- Role-Based Access Control (RBAC)
- Conditional Access Policies
- Privileged Identity Management (PIM)
- App Registrations and Service Principals

### Module 3: GCP IAM
- IAM Roles (Basic, Predefined, Custom)
- Service Accounts and Keys
- Workload Identity Federation
- Organization Policies
- VPC Service Controls

### Module 4: Cross-Cloud Federation
- Azure AD as Central IdP
- AWS SAML/OIDC Federation
- GCP Workload Identity Federation
- Single Sign-On (SSO) across clouds

---

## Skills Demonstrated

| Skill Area | Technologies |
|------------|--------------|
| **Cloud Security** | IAM policies, least privilege, zero trust |
| **Identity Federation** | SAML 2.0, OIDC, workload identity |
| **Infrastructure as Code** | Terraform multi-provider configs |
| **Compliance** | CIS benchmarks, cloud security frameworks |
| **Automation** | Python boto3, Azure SDK, GCP client libraries |

---

## Prerequisites

- AWS Account (Free Tier eligible)
- Azure Account (Free Tier eligible)
- GCP Account (Free Tier eligible)
- Terraform >= 1.0
- AWS CLI, Azure CLI, gcloud CLI

---

## Quick Start

```bash
# Clone the repository
git clone https://github.com/YOUR_USERNAME/multi-cloud-iam-lab.git
cd multi-cloud-iam-lab

# Initialize Terraform for each provider
cd terraform/aws && terraform init
cd ../azure && terraform init
cd ../gcp && terraform init

# Deploy (update variables first!)
terraform plan
terraform apply
```

---

## Security Considerations

- All credentials use environment variables or cloud provider credential chains
- No hardcoded secrets in any configuration files
- Follows principle of least privilege
- Implements defense in depth across all clouds

---

## Certifications Alignment

This lab helps prepare for:
- **AWS**: Solutions Architect, Security Specialty
- **Azure**: AZ-500 (Security Engineer), SC-300 (Identity)
- **GCP**: Professional Cloud Security Engineer
- **Vendor-Neutral**: CCSP, CCSK

---

## Author

**Sheniah Ferguson**
IAM Engineer | Cloud Security Professional

---

*This is an educational lab environment. All configurations are for learning purposes.*
