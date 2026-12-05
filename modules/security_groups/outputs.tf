output "security_group_ids" {
  description = "Map of SG key => security group ID."
  value       = { for k, sg in aws_security_group.this : k => sg.id }
}

output "eks_cluster_sg_id" {
  description = "Additional security group for the EKS control plane."
  value       = aws_security_group.this["eks_cluster"].id
}

output "eks_nodes_sg_id" {
  description = "Security group for EKS worker nodes."
  value       = aws_security_group.this["eks_nodes"].id
}

output "jenkins_master_sg_id" {
  description = "Security group for the Jenkins Master."
  value       = aws_security_group.this["jenkins_master"].id
}

output "jenkins_agent_sg_id" {
  description = "Security group for the Jenkins Agent."
  value       = aws_security_group.this["jenkins_agent"].id
}

output "k8s_tools_sg_id" {
  description = "Security group for the Kubernetes tools machine."
  value       = aws_security_group.this["k8s_tools"].id
}

output "efs_sg_id" {
  description = "Security group for EFS mount targets."
  value       = aws_security_group.this["efs"].id
}
