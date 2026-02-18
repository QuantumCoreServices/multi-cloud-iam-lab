# AWS IAM Lab - Terraform Configuration
# Author: Sheniah Ferguson

terraform {
  required_version = ">= 1.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = "multi-cloud-iam-lab"
      Environment = var.environment
      ManagedBy   = "terraform"
    }
  }
}

# Data source for current account
data "aws_caller_identity" "current" {}
data "aws_region" "current" {}
