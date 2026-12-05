############################################
# Context
############################################
output "aws_account_id" {
  description = "Account Terraform is running against."
  value       = data.aws_caller_identity.current.account_id
}

output "aws_region" {
  description = "Region in use (must be eu-west-3)."
  value       = data.aws_region.current.region
}

output "name_prefix" {
  description = "Prefix used in all resource names."
  value       = local.name_prefix
}

############################################
# Network
############################################
output "vpc_id" {
  description = "VPC ID."
  value       = module.vpc.vpc_id
}

output "vpc_cidr" {
  description = "VPC CIDR."
  value       = module.vpc.vpc_cidr_block
}

output "internet_gateway_id" {
  description = "Internet Gateway ID."
  value       = module.internet_gateway.internet_gateway_id
}

output "public_subnet_ids" {
  description = "Public subnet IDs by name."
  value       = module.subnets.public_subnet_ids
}

output "private_subnet_ids" {
  description = "Private subnet IDs by name."
  value       = module.subnets.private_subnet_ids
}

output "nat_gateway_ids" {
  description = "NAT Gateway IDs by AZ."
  value       = module.nat_gateway.nat_gateway_ids
}

output "nat_public_ips" {
  description = "NAT Gateway Elastic IPs by AZ (egress IP of private subnets)."
  value       = module.nat_gateway.nat_public_ips
}

output "public_route_table_id" {
  description = "Public route table ID."
  value       = module.route_tables.public_route_table_id
}

output "private_route_table_ids" {
  description = "Private route table IDs by private subnet name."
  value       = module.route_tables.private_route_table_ids
}

############################################
# Security & IAM
############################################
output "security_group_ids" {
  description = "Security group IDs by key."
  value       = module.security_groups.security_group_ids
}

output "eks_node_role_arn" {
  description = "IAM role ARN for future EKS worker nodes."
  value       = module.iam_eks_nodes.role_arn
}

output "efs_csi_role_arn" {
  description = "IAM role ARN for the EFS CSI driver."
  value       = module.iam_efs_csi.role_arn
}

############################################
# EC2
############################################
output "jenkins_master" {
  description = "Jenkins Master instance details."
  value = {
    id         = module.jenkins_master.instance_id
    private_ip = module.jenkins_master.private_ip
    public_ip  = module.jenkins_master.public_ip
  }
}

output "jenkins_agent" {
  description = "Jenkins Agent instance details."
  value = {
    id         = module.jenkins_agent.instance_id
    private_ip = module.jenkins_agent.private_ip
  }
}

output "k8s_tools" {
  description = "Kubernetes tools instance details."
  value = {
    id         = module.k8s_tools.instance_id
    private_ip = module.k8s_tools.private_ip
    public_ip  = module.k8s_tools.public_ip
  }
}

output "ssm_connect_commands" {
  description = "Session Manager commands (requires the session-manager-plugin locally)."
  value = var.enable_ssm ? {
    jenkins_master = "aws ssm start-session --region eu-west-3 --target ${module.jenkins_master.instance_id}"
    jenkins_agent  = "aws ssm start-session --region eu-west-3 --target ${module.jenkins_agent.instance_id}"
    k8s_tools      = "aws ssm start-session --region eu-west-3 --target ${module.k8s_tools.instance_id}"
  } : {}
}

############################################
# EFS
############################################
output "efs_file_system_id" {
  description = "EFS file system ID."
  value       = module.efs.file_system_id
}

output "efs_dns_name" {
  description = "EFS DNS name."
  value       = module.efs.dns_name
}

output "efs_mount_targets" {
  description = "EFS mount targets by subnet name."
  value       = module.efs.mount_targets
}

############################################
# EKS (prepared only)
############################################
output "eks_planned_cluster_name" {
  description = "Name the EKS cluster will get when activated (not created yet)."
  value       = local.eks_cluster_name
}
