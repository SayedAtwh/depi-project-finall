output "role_arn" {
  description = "ARN of the EFS CSI driver IAM role (null in IRSA mode until the OIDC provider is supplied)."
  value       = try(aws_iam_role.this[0].arn, null)
}

output "role_name" {
  description = "Name of the EFS CSI driver IAM role."
  value       = try(aws_iam_role.this[0].name, null)
}

output "auth_method" {
  description = "Authentication method the role is prepared for."
  value       = var.auth_method
}

output "controller_service_account" {
  description = "Service account to bind to this role when the cluster is created."
  value       = "${var.namespace}/efs-csi-controller-sa"
}
