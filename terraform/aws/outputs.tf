# AWS IAM Lab - Outputs

output "account_id" {
  description = "AWS Account ID"
  value       = data.aws_caller_identity.current.account_id
}

output "region" {
  description = "AWS Region"
  value       = data.aws_region.current.name
}

output "iam_groups" {
  description = "Created IAM Groups"
  value = {
    administrators = aws_iam_group.administrators.arn
    developers     = aws_iam_group.developers.arn
    readonly       = aws_iam_group.readonly.arn
  }
}

output "ec2_instance_profile" {
  description = "EC2 Instance Profile ARN"
  value       = aws_iam_instance_profile.ec2_app_profile.arn
}

output "lambda_role_arn" {
  description = "Lambda Execution Role ARN"
  value       = aws_iam_role.lambda_execution_role.arn
}

output "azure_federation_role" {
  description = "Azure AD Federated Role ARN"
  value       = var.enable_azure_federation ? aws_iam_role.azure_federated_role[0].arn : null
}

output "github_actions_role" {
  description = "GitHub Actions Role ARN"
  value       = var.enable_github_actions ? aws_iam_role.github_actions_role[0].arn : null
}
