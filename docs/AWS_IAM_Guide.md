# AWS IAM Security Guide

## Comprehensive Identity and Access Management on AWS

---

## Overview

AWS Identity and Access Management (IAM) enables you to manage access to AWS services and resources securely. This guide covers IAM fundamentals, best practices, and advanced configurations.

---

## IAM Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                      AWS ACCOUNT                                 │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  ┌─────────────┐    ┌─────────────┐    ┌─────────────┐         │
│  │    USERS    │    │   GROUPS    │    │    ROLES    │         │
│  │             │    │             │    │             │         │
│  │ • Permanent │    │ • Collection│    │ • Temporary │         │
│  │ • Long-term │    │   of users  │    │ • Assumable │         │
│  │   creds     │    │ • Shared    │    │ • No creds  │         │
│  │             │    │   policies  │    │   stored    │         │
│  └──────┬──────┘    └──────┬──────┘    └──────┬──────┘         │
│         │                  │                  │                 │
│         └──────────────────┼──────────────────┘                 │
│                            │                                    │
│                            ▼                                    │
│                   ┌─────────────────┐                          │
│                   │    POLICIES     │                          │
│                   │                 │                          │
│                   │ • AWS Managed   │                          │
│                   │ • Customer Mgd  │                          │
│                   │ • Inline        │                          │
│                   └────────┬────────┘                          │
│                            │                                    │
│                            ▼                                    │
│                   ┌─────────────────┐                          │
│                   │   RESOURCES     │                          │
│                   │                 │                          │
│                   │ • S3 Buckets    │                          │
│                   │ • EC2 Instances │                          │
│                   │ • Lambda Funcs  │                          │
│                   │ • RDS Databases │                          │
│                   └─────────────────┘                          │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

---

## Core Concepts

### 1. IAM Users

Long-term identities for people or applications.

```json
{
  "User": {
    "UserName": "john.doe",
    "UserId": "AIDAEXAMPLE123456789",
    "Arn": "arn:aws:iam::123456789012:user/john.doe",
    "CreateDate": "2024-01-15T10:00:00Z"
  }
}
```

### 2. IAM Groups

Collections of users with shared permissions.

```json
{
  "GroupName": "Developers",
  "GroupId": "AGPAEXAMPLE123456789",
  "Arn": "arn:aws:iam::123456789012:group/Developers",
  "AttachedPolicies": [
    "arn:aws:iam::aws:policy/AmazonEC2ReadOnlyAccess",
    "arn:aws:iam::aws:policy/AmazonS3ReadOnlyAccess"
  ]
}
```

### 3. IAM Roles

Temporary credentials for trusted entities.

```json
{
  "RoleName": "EC2-S3-Access-Role",
  "AssumeRolePolicyDocument": {
    "Version": "2012-10-17",
    "Statement": [
      {
        "Effect": "Allow",
        "Principal": {
          "Service": "ec2.amazonaws.com"
        },
        "Action": "sts:AssumeRole"
      }
    ]
  }
}
```

---

## IAM Policy Structure

### Policy Components

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "AllowS3ReadAccess",
      "Effect": "Allow",
      "Action": [
        "s3:GetObject",
        "s3:ListBucket"
      ],
      "Resource": [
        "arn:aws:s3:::example-bucket",
        "arn:aws:s3:::example-bucket/*"
      ],
      "Condition": {
        "IpAddress": {
          "aws:SourceIp": "10.0.0.0/8"
        }
      }
    }
  ]
}
```

### Policy Elements

| Element | Description |
|---------|-------------|
| **Version** | Policy language version (always "2012-10-17") |
| **Statement** | Array of permission statements |
| **Sid** | Statement identifier (optional) |
| **Effect** | Allow or Deny |
| **Action** | API actions (e.g., s3:GetObject) |
| **Resource** | ARN of resources |
| **Condition** | Optional conditions for access |

---

## Common IAM Policies

### Administrator Access
```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": "*",
      "Resource": "*"
    }
  ]
}
```

### Read-Only Access
```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "ec2:Describe*",
        "s3:Get*",
        "s3:List*",
        "rds:Describe*"
      ],
      "Resource": "*"
    }
  ]
}
```

### Least Privilege Example
```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "AllowSpecificS3Bucket",
      "Effect": "Allow",
      "Action": [
        "s3:GetObject",
        "s3:PutObject"
      ],
      "Resource": "arn:aws:s3:::my-app-data/*"
    },
    {
      "Sid": "AllowListBucket",
      "Effect": "Allow",
      "Action": "s3:ListBucket",
      "Resource": "arn:aws:s3:::my-app-data"
    }
  ]
}
```

---

## Cross-Account Access

### Trust Policy (Account B Role)
```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "AWS": "arn:aws:iam::111111111111:root"
      },
      "Action": "sts:AssumeRole",
      "Condition": {
        "StringEquals": {
          "sts:ExternalId": "unique-external-id"
        }
      }
    }
  ]
}
```

### Assuming Cross-Account Role
```bash
aws sts assume-role \
  --role-arn arn:aws:iam::222222222222:role/CrossAccountRole \
  --role-session-name MySession \
  --external-id unique-external-id
```

---

## OIDC Federation

### Configure OIDC Provider
```hcl
resource "aws_iam_openid_connect_provider" "azure_ad" {
  url             = "https://sts.windows.net/${var.azure_tenant_id}/"
  client_id_list  = [var.azure_app_client_id]
  thumbprint_list = [var.azure_ad_thumbprint]
}
```

### Role for OIDC
```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "Federated": "arn:aws:iam::123456789012:oidc-provider/sts.windows.net/${TENANT_ID}/"
      },
      "Action": "sts:AssumeRoleWithWebIdentity",
      "Condition": {
        "StringEquals": {
          "sts.windows.net/${TENANT_ID}/:aud": "${CLIENT_ID}"
        }
      }
    }
  ]
}
```

---

## AWS Organizations & SCPs

### Service Control Policy Example
```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "DenyLeaveOrganization",
      "Effect": "Deny",
      "Action": "organizations:LeaveOrganization",
      "Resource": "*"
    },
    {
      "Sid": "DenyRootUser",
      "Effect": "Deny",
      "Action": "*",
      "Resource": "*",
      "Condition": {
        "StringLike": {
          "aws:PrincipalArn": "arn:aws:iam::*:root"
        }
      }
    }
  ]
}
```

---

## Security Best Practices

### 1. Enable MFA
```bash
# List MFA devices
aws iam list-mfa-devices --user-name john.doe

# Enable virtual MFA
aws iam enable-mfa-device \
  --user-name john.doe \
  --serial-number arn:aws:iam::123456789012:mfa/john.doe \
  --authentication-code1 123456 \
  --authentication-code2 789012
```

### 2. Rotate Access Keys
```bash
# List access keys
aws iam list-access-keys --user-name john.doe

# Create new key
aws iam create-access-key --user-name john.doe

# Delete old key
aws iam delete-access-key --user-name john.doe --access-key-id AKIAOLD
```

### 3. Use IAM Access Analyzer
```bash
# List findings
aws accessanalyzer list-findings --analyzer-arn arn:aws:access-analyzer:us-east-1:123456789012:analyzer/MyAnalyzer
```

---

## CLI Quick Reference

```bash
# Users
aws iam create-user --user-name john.doe
aws iam delete-user --user-name john.doe
aws iam list-users

# Groups
aws iam create-group --group-name Developers
aws iam add-user-to-group --user-name john.doe --group-name Developers

# Roles
aws iam create-role --role-name MyRole --assume-role-policy-document file://trust-policy.json
aws iam attach-role-policy --role-name MyRole --policy-arn arn:aws:iam::aws:policy/AmazonS3ReadOnlyAccess

# Policies
aws iam create-policy --policy-name MyPolicy --policy-document file://policy.json
aws iam list-policies --scope Local

# Credentials Report
aws iam generate-credential-report
aws iam get-credential-report
```

---

## Troubleshooting

### Policy Simulator
```bash
aws iam simulate-principal-policy \
  --policy-source-arn arn:aws:iam::123456789012:user/john.doe \
  --action-names s3:GetObject \
  --resource-arns arn:aws:s3:::my-bucket/file.txt
```

### Decode Authorization Message
```bash
aws sts decode-authorization-message --encoded-message <encoded-message>
```

---

*AWS IAM Documentation - Multi-Cloud IAM Lab*
