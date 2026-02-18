# Azure Entra ID Lab - Terraform Configuration
# Author: Sheniah Ferguson

terraform {
  required_version = ">= 1.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.0"
    }
    azuread = {
      source  = "hashicorp/azuread"
      version = "~> 2.0"
    }
  }
}

provider "azurerm" {
  features {}
  subscription_id = var.subscription_id
}

provider "azuread" {
  tenant_id = var.tenant_id
}

# Data sources
data "azuread_client_config" "current" {}
data "azurerm_subscription" "current" {}

# =============================================================================
# Azure AD Groups
# =============================================================================

resource "azuread_group" "administrators" {
  display_name     = "Cloud-Administrators"
  security_enabled = true
  description      = "Cloud platform administrators"
}

resource "azuread_group" "developers" {
  display_name     = "Cloud-Developers"
  security_enabled = true
  description      = "Application developers"
}

resource "azuread_group" "security_team" {
  display_name     = "Security-Team"
  security_enabled = true
  description      = "Security operations team"
}

# =============================================================================
# Azure RBAC Role Assignments
# =============================================================================

resource "azurerm_role_assignment" "admin_contributor" {
  scope                = data.azurerm_subscription.current.id
  role_definition_name = "Contributor"
  principal_id         = azuread_group.administrators.object_id
}

resource "azurerm_role_assignment" "dev_contributor_rg" {
  scope                = azurerm_resource_group.dev.id
  role_definition_name = "Contributor"
  principal_id         = azuread_group.developers.object_id
}

resource "azurerm_role_assignment" "security_reader" {
  scope                = data.azurerm_subscription.current.id
  role_definition_name = "Security Reader"
  principal_id         = azuread_group.security_team.object_id
}

# =============================================================================
# Resource Groups
# =============================================================================

resource "azurerm_resource_group" "dev" {
  name     = "rg-${var.environment}-dev"
  location = var.location

  tags = {
    Environment = var.environment
    Project     = "multi-cloud-iam-lab"
  }
}

resource "azurerm_resource_group" "prod" {
  name     = "rg-${var.environment}-prod"
  location = var.location

  tags = {
    Environment = var.environment
    Project     = "multi-cloud-iam-lab"
  }
}

# =============================================================================
# App Registration for Cross-Cloud Federation
# =============================================================================

resource "azuread_application" "aws_federation" {
  display_name = "AWS-Cross-Cloud-Federation"

  web {
    redirect_uris = ["https://signin.aws.amazon.com/saml"]
  }

  required_resource_access {
    resource_app_id = "00000003-0000-0000-c000-000000000000" # Microsoft Graph

    resource_access {
      id   = "e1fe6dd8-ba31-4d61-89e7-88639da4683d" # User.Read
      type = "Scope"
    }
  }
}

resource "azuread_service_principal" "aws_federation" {
  client_id = azuread_application.aws_federation.client_id
}

resource "azuread_application" "gcp_federation" {
  display_name = "GCP-Cross-Cloud-Federation"

  required_resource_access {
    resource_app_id = "00000003-0000-0000-c000-000000000000"

    resource_access {
      id   = "e1fe6dd8-ba31-4d61-89e7-88639da4683d"
      type = "Scope"
    }
  }
}

resource "azuread_service_principal" "gcp_federation" {
  client_id = azuread_application.gcp_federation.client_id
}

# =============================================================================
# Custom Role Definition
# =============================================================================

resource "azurerm_role_definition" "vm_operator" {
  name        = "VM-Operator"
  scope       = data.azurerm_subscription.current.id
  description = "Can start, stop, and restart VMs"

  permissions {
    actions = [
      "Microsoft.Compute/virtualMachines/start/action",
      "Microsoft.Compute/virtualMachines/restart/action",
      "Microsoft.Compute/virtualMachines/deallocate/action",
      "Microsoft.Compute/virtualMachines/read",
      "Microsoft.Compute/virtualMachines/instanceView/read"
    ]
    not_actions = []
  }

  assignable_scopes = [
    data.azurerm_subscription.current.id
  ]
}

# =============================================================================
# Variables
# =============================================================================

variable "subscription_id" {
  description = "Azure Subscription ID"
  type        = string
}

variable "tenant_id" {
  description = "Azure AD Tenant ID"
  type        = string
}

variable "location" {
  description = "Azure region"
  type        = string
  default     = "eastus"
}

variable "environment" {
  description = "Environment name"
  type        = string
  default     = "lab"
}

# =============================================================================
# Outputs
# =============================================================================

output "tenant_id" {
  description = "Azure AD Tenant ID"
  value       = data.azuread_client_config.current.tenant_id
}

output "subscription_id" {
  description = "Azure Subscription ID"
  value       = data.azurerm_subscription.current.subscription_id
}

output "groups" {
  description = "Created Azure AD Groups"
  value = {
    administrators = azuread_group.administrators.object_id
    developers     = azuread_group.developers.object_id
    security_team  = azuread_group.security_team.object_id
  }
}

output "aws_federation_app_id" {
  description = "AWS Federation App Registration ID"
  value       = azuread_application.aws_federation.client_id
}

output "gcp_federation_app_id" {
  description = "GCP Federation App Registration ID"
  value       = azuread_application.gcp_federation.client_id
}
