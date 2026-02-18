# AWS IAM Resources
# Multi-Cloud IAM Lab

# =============================================================================
# IAM Groups
# =============================================================================

resource "aws_iam_group" "administrators" {
  name = "Administrators"
  path = "/"
}

resource "aws_iam_group" "developers" {
  name = "Developers"
  path = "/"
}

resource "aws_iam_group" "readonly" {
  name = "ReadOnly"
  path = "/"
}

# =============================================================================
# IAM Group Policy Attachments
# =============================================================================

resource "aws_iam_group_policy_attachment" "admin_policy" {
  group      = aws_iam_group.administrators.name
  policy_arn = "arn:aws:iam::aws:policy/AdministratorAccess"
}

resource "aws_iam_group_policy_attachment" "developer_ec2" {
  group      = aws_iam_group.developers.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2FullAccess"
}

resource "aws_iam_group_policy_attachment" "developer_s3" {
  group      = aws_iam_group.developers.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonS3FullAccess"
}

resource "aws_iam_group_policy_attachment" "readonly_policy" {
  group      = aws_iam_group.readonly.name
  policy_arn = "arn:aws:iam::aws:policy/ReadOnlyAccess"
}

# =============================================================================
# Custom IAM Policy - Least Privilege Example
# =============================================================================

resource "aws_iam_policy" "s3_specific_bucket" {
  name        = "S3SpecificBucketAccess"
  description = "Least privilege access to specific S3 bucket"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "ListBucket"
        Effect = "Allow"
        Action = [
          "s3:ListBucket",
          "s3:GetBucketLocation"
        ]
        Resource = "arn:aws:s3:::${var.app_bucket_name}"
      },
      {
        Sid    = "ObjectAccess"
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject"
        ]
        Resource = "arn:aws:s3:::${var.app_bucket_name}/*"
      }
    ]
  })
}

# =============================================================================
# IAM Role for EC2 Instances
# =============================================================================

resource "aws_iam_role" "ec2_app_role" {
  name = "EC2-Application-Role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })

  tags = {
    Name = "EC2 Application Role"
  }
}

resource "aws_iam_role_policy_attachment" "ec2_s3_access" {
  role       = aws_iam_role.ec2_app_role.name
  policy_arn = aws_iam_policy.s3_specific_bucket.arn
}

resource "aws_iam_instance_profile" "ec2_app_profile" {
  name = "EC2-Application-Profile"
  role = aws_iam_role.ec2_app_role.name
}

# =============================================================================
# IAM Role for Lambda Functions
# =============================================================================

resource "aws_iam_role" "lambda_execution_role" {
  name = "Lambda-Execution-Role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "lambda.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "lambda_basic" {
  role       = aws_iam_role.lambda_execution_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

# =============================================================================
# Cross-Account Role (for multi-account setup)
# =============================================================================

resource "aws_iam_role" "cross_account_role" {
  count = var.enable_cross_account ? 1 : 0
  name  = "CrossAccountAccessRole"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          AWS = "arn:aws:iam::${var.trusted_account_id}:root"
        }
        Action = "sts:AssumeRole"
        Condition = {
          StringEquals = {
            "sts:ExternalId" = var.external_id
          }
        }
      }
    ]
  })
}

# =============================================================================
# OIDC Provider for Azure AD Federation
# =============================================================================

resource "aws_iam_openid_connect_provider" "azure_ad" {
  count = var.enable_azure_federation ? 1 : 0

  url             = "https://sts.windows.net/${var.azure_tenant_id}/"
  client_id_list  = [var.azure_app_client_id]
  thumbprint_list = [var.azure_ad_thumbprint]

  tags = {
    Name = "AzureAD-OIDC-Provider"
  }
}

resource "aws_iam_role" "azure_federated_role" {
  count = var.enable_azure_federation ? 1 : 0
  name  = "AzureAD-Federated-Role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Federated = aws_iam_openid_connect_provider.azure_ad[0].arn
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

# =============================================================================
# OIDC Provider for GitHub Actions
# =============================================================================

resource "aws_iam_openid_connect_provider" "github" {
  count = var.enable_github_actions ? 1 : 0

  url             = "https://token.actions.githubusercontent.com"
  client_id_list  = ["sts.amazonaws.com"]
  thumbprint_list = ["6938fd4d98bab03faadb97b34396831e3780aea1"]

  tags = {
    Name = "GitHub-Actions-OIDC"
  }
}

resource "aws_iam_role" "github_actions_role" {
  count = var.enable_github_actions ? 1 : 0
  name  = "GitHubActions-Deploy-Role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Federated = aws_iam_openid_connect_provider.github[0].arn
        }
        Action = "sts:AssumeRoleWithWebIdentity"
        Condition = {
          StringLike = {
            "token.actions.githubusercontent.com:sub" = "repo:${var.github_org}/${var.github_repo}:*"
          }
          StringEquals = {
            "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"
          }
        }
      }
    ]
  })
}

# =============================================================================
# Password Policy
# =============================================================================

resource "aws_iam_account_password_policy" "strict" {
  minimum_password_length        = 14
  require_lowercase_characters   = true
  require_numbers                = true
  require_uppercase_characters   = true
  require_symbols                = true
  allow_users_to_change_password = true
  max_password_age               = 90
  password_reuse_prevention      = 24
}
