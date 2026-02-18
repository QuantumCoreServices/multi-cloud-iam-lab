# AWS IAM Lab - Variables

variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "environment" {
  description = "Environment name"
  type        = string
  default     = "lab"
}

variable "app_bucket_name" {
  description = "S3 bucket name for application data"
  type        = string
  default     = "my-app-data-bucket"
}

# Cross-Account Variables
variable "enable_cross_account" {
  description = "Enable cross-account role"
  type        = bool
  default     = false
}

variable "trusted_account_id" {
  description = "AWS Account ID to trust for cross-account access"
  type        = string
  default     = "000000000000"
}

variable "external_id" {
  description = "External ID for cross-account role assumption"
  type        = string
  default     = "change-me-to-unique-value"
  sensitive   = true
}

# Azure AD Federation Variables
variable "enable_azure_federation" {
  description = "Enable Azure AD OIDC federation"
  type        = bool
  default     = false
}

variable "azure_tenant_id" {
  description = "Azure AD Tenant ID"
  type        = string
  default     = "00000000-0000-0000-0000-000000000000"
}

variable "azure_app_client_id" {
  description = "Azure AD App Registration Client ID"
  type        = string
  default     = "00000000-0000-0000-0000-000000000000"
}

variable "azure_ad_thumbprint" {
  description = "Azure AD certificate thumbprint"
  type        = string
  default     = "0000000000000000000000000000000000000000"
}

# GitHub Actions Variables
variable "enable_github_actions" {
  description = "Enable GitHub Actions OIDC federation"
  type        = bool
  default     = false
}

variable "github_org" {
  description = "GitHub organization name"
  type        = string
  default     = "my-org"
}

variable "github_repo" {
  description = "GitHub repository name"
  type        = string
  default     = "my-repo"
}
