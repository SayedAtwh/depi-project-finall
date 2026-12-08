output "vpc_id" {
  description = "ID of the VPC."
  value       = module.vpc.vpc_id
}

output "public_subnet_ids" {
  description = "IDs of the public subnets."
  value       = module.vpc.public_subnet_ids
}

output "private_subnet_ids" {
  description = "IDs of the private subnets."
  value       = module.vpc.private_subnet_ids
}

output "availability_zones" {
  description = "Availability Zones used for subnet placement."
  value       = module.vpc.availability_zones
}

output "nat_gateway_id" {
  description = "ID of the NAT Gateway."
  value       = module.vpc.nat_gateway_id
}

output "bastion_instance_id" {
  value = module.ec2.bastion_instance_id
}

output "bastion_public_ip" {
  value = module.ec2.bastion_public_ip
}

output "jenkins_master_instance_id" {
  value = module.ec2.jenkins_master_instance_id
}

output "jenkins_master_private_ip" {
  value = module.ec2.jenkins_master_private_ip
}

output "jenkins_agent_instance_id" {
  value = module.ec2.jenkins_agent_instance_id
}

output "jenkins_agent_private_ip" {
  value = module.ec2.jenkins_agent_private_ip
}

output "sonarqube_instance_id" {
  value = module.ec2.sonarqube_instance_id
}

output "sonarqube_private_ip" {
  value = module.ec2.sonarqube_private_ip
}

output "cluster_name" {
  value = module.eks.cluster_name
}

output "cluster_endpoint" {
  value = module.eks.cluster_endpoint
}

output "cluster_security_group_id" {
  value = module.eks.cluster_security_group_id
}

output "node_group_name" {
  value = module.eks.node_group_name
}

output "efs_id" {
  value = module.efs.efs_id
}

output "efs_dns_name" {
  value = module.efs.efs_dns_name
}

output "frontend_repository_url" {
  value = module.ecr.frontend_repository_url
}

output "backend_repository_url" {
  value = module.ecr.backend_repository_url
}

output "oidc_provider_arn" {
  value = module.eks_addons.oidc_provider_arn
}

output "load_balancer_controller_role_arn" {
  value = module.eks_addons.load_balancer_controller_role_arn
}

output "efs_csi_role_arn" {
  value = module.eks_addons.efs_csi_role_arn
}
