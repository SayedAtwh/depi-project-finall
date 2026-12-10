output "oidc_provider_arn" {
  value = aws_iam_openid_connect_provider.eks.arn
}

output "load_balancer_controller_role_arn" {
  value = aws_iam_role.load_balancer_controller.arn
}

output "efs_csi_role_arn" {
  value = aws_iam_role.efs_csi.arn
}
