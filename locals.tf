locals {
  # ---------------- Naming & tags ----------------
  name_prefix      = "${var.project_name}-${var.environment}"
  eks_cluster_name = coalesce(var.eks_cluster_name, "${local.name_prefix}-eks")

  common_tags = merge(
    {
      Project     = var.project_name
      Environment = var.environment
      ManagedBy   = "terraform"
      Region      = var.aws_region
    },
    var.additional_tags,
  )

  # ---------------- NAT Gateway placement ----------------
  public_subnet_ids_by_az = {
    for k, s in var.public_subnets : s.availability_zone => module.subnets.public_subnet_ids[k]...
  }

  private_azs = distinct([for s in values(var.private_subnets) : s.availability_zone])

  single_nat_az = var.public_subnets[var.nat_public_subnet_key].availability_zone

  # AZ => public subnet ID that hosts a NAT Gateway
  nat_subnet_ids = var.nat_gateway_mode == "single" ? {
    (local.single_nat_az) = module.subnets.public_subnet_ids[var.nat_public_subnet_key]
    } : {
    for az in local.private_azs : az => local.public_subnet_ids_by_az[az][0]
  }

  # private subnet name => NAT Gateway ID for its default route
  private_subnet_nat_gateway_ids = {
    for k, s in var.private_subnets : k => (
      var.nat_gateway_mode == "single"
      ? module.nat_gateway.nat_gateway_ids[local.single_nat_az]
      : module.nat_gateway.nat_gateway_ids[s.availability_zone]
    )
  }

  # ---------------- EC2 placement ----------------
  all_subnet_ids = merge(module.subnets.public_subnet_ids, module.subnets.private_subnet_ids)

  jenkins_master_is_public = contains(keys(var.public_subnets), var.jenkins_master_subnet_key)
  jenkins_agent_is_public  = contains(keys(var.public_subnets), var.jenkins_agent_subnet_key)
  k8s_tools_is_public      = contains(keys(var.public_subnets), var.k8s_tools_subnet_key)

  # ---------------- AMI (Amazon Linux 2023, resolved in eu-west-3) ----------------
  ami_id = coalesce(var.ami_id, try(data.aws_ssm_parameter.al2023[0].insecure_value, null))

  arch_to_k8s = {
    x86_64 = "amd64"
    arm64  = "arm64"
  }
}
