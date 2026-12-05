output "role_arn" {
  description = "ARN of the EKS worker node IAM role."
  value       = aws_iam_role.this.arn
}

output "role_name" {
  description = "Name of the EKS worker node IAM role."
  value       = aws_iam_role.this.name
}

output "attached_policy_arns" {
  description = "Managed policies attached to the node role."
  value       = values(local.policies)
}
