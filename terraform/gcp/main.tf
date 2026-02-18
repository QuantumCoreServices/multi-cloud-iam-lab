# GCP IAM Lab - Terraform Configuration
# Author: Sheniah Ferguson

terraform {
  required_version = ">= 1.0"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 5.0"
    }
    google-beta = {
      source  = "hashicorp/google-beta"
      version = "~> 5.0"
    }
  }
}

provider "google" {
  project = var.project_id
  region  = var.region
}

provider "google-beta" {
  project = var.project_id
  region  = var.region
}

# =============================================================================
# Service Accounts
# =============================================================================

resource "google_service_account" "app_sa" {
  account_id   = "app-service-account"
  display_name = "Application Service Account"
  description  = "Service account for application workloads"
}

resource "google_service_account" "cicd_sa" {
  account_id   = "cicd-service-account"
  display_name = "CI/CD Service Account"
  description  = "Service account for CI/CD pipelines"
}

resource "google_service_account" "federated_sa" {
  account_id   = "azure-federated-sa"
  display_name = "Azure Federated Service Account"
  description  = "Service account for Azure AD federation"
}

# =============================================================================
# IAM Bindings
# =============================================================================

# App Service Account - Storage access
resource "google_project_iam_member" "app_storage" {
  project = var.project_id
  role    = "roles/storage.objectViewer"
  member  = "serviceAccount:${google_service_account.app_sa.email}"
}

# CI/CD Service Account - Deploy permissions
resource "google_project_iam_member" "cicd_deploy" {
  project = var.project_id
  role    = "roles/run.developer"
  member  = "serviceAccount:${google_service_account.cicd_sa.email}"
}

resource "google_project_iam_member" "cicd_storage" {
  project = var.project_id
  role    = "roles/storage.admin"
  member  = "serviceAccount:${google_service_account.cicd_sa.email}"
}

# =============================================================================
# Custom IAM Role
# =============================================================================

resource "google_project_iam_custom_role" "compute_operator" {
  role_id     = "computeOperator"
  title       = "Compute Operator"
  description = "Can start, stop, and restart Compute Engine instances"
  permissions = [
    "compute.instances.get",
    "compute.instances.list",
    "compute.instances.start",
    "compute.instances.stop",
    "compute.instances.reset",
    "compute.zones.list",
  ]
}

# =============================================================================
# Workload Identity Pool (for Azure AD Federation)
# =============================================================================

resource "google_iam_workload_identity_pool" "azure_pool" {
  provider                  = google-beta
  workload_identity_pool_id = "azure-identity-pool"
  display_name              = "Azure AD Identity Pool"
  description               = "Identity pool for Azure AD workload federation"
}

resource "google_iam_workload_identity_pool_provider" "azure_provider" {
  provider                           = google-beta
  workload_identity_pool_id          = google_iam_workload_identity_pool.azure_pool.workload_identity_pool_id
  workload_identity_pool_provider_id = "azure-ad-provider"
  display_name                       = "Azure AD Provider"

  oidc {
    issuer_uri = "https://sts.windows.net/${var.azure_tenant_id}/"
  }

  attribute_mapping = {
    "google.subject"  = "assertion.sub"
    "attribute.tid"   = "assertion.tid"
    "attribute.email" = "assertion.email"
  }

  attribute_condition = "assertion.tid == '${var.azure_tenant_id}'"
}

# Grant federated SA impersonation
resource "google_service_account_iam_member" "azure_workload_identity" {
  service_account_id = google_service_account.federated_sa.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.azure_pool.name}/*"
}

# =============================================================================
# Workload Identity Pool (for GitHub Actions)
# =============================================================================

resource "google_iam_workload_identity_pool" "github_pool" {
  provider                  = google-beta
  workload_identity_pool_id = "github-actions-pool"
  display_name              = "GitHub Actions Pool"
  description               = "Identity pool for GitHub Actions"
}

resource "google_iam_workload_identity_pool_provider" "github_provider" {
  provider                           = google-beta
  workload_identity_pool_id          = google_iam_workload_identity_pool.github_pool.workload_identity_pool_id
  workload_identity_pool_provider_id = "github-provider"
  display_name                       = "GitHub Actions Provider"

  oidc {
    issuer_uri = "https://token.actions.githubusercontent.com"
  }

  attribute_mapping = {
    "google.subject"       = "assertion.sub"
    "attribute.actor"      = "assertion.actor"
    "attribute.repository" = "assertion.repository"
  }

  attribute_condition = "assertion.repository_owner == '${var.github_org}'"
}

# =============================================================================
# Variables
# =============================================================================

variable "project_id" {
  description = "GCP Project ID"
  type        = string
}

variable "region" {
  description = "GCP region"
  type        = string
  default     = "us-central1"
}

variable "azure_tenant_id" {
  description = "Azure AD Tenant ID for federation"
  type        = string
  default     = "00000000-0000-0000-0000-000000000000"
}

variable "github_org" {
  description = "GitHub organization name"
  type        = string
  default     = "my-org"
}

# =============================================================================
# Outputs
# =============================================================================

output "project_id" {
  description = "GCP Project ID"
  value       = var.project_id
}

output "service_accounts" {
  description = "Created Service Accounts"
  value = {
    app       = google_service_account.app_sa.email
    cicd      = google_service_account.cicd_sa.email
    federated = google_service_account.federated_sa.email
  }
}

output "workload_identity_pool" {
  description = "Azure Workload Identity Pool name"
  value       = google_iam_workload_identity_pool.azure_pool.name
}

output "github_workload_identity_pool" {
  description = "GitHub Workload Identity Pool name"
  value       = google_iam_workload_identity_pool.github_pool.name
}
