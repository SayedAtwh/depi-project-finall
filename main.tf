############################################
# Data sources (read-only, eu-west-3)
############################################
data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

# Latest Amazon Linux 2023 AMI published by AWS *in this region*.
data "aws_ssm_parameter" "al2023" {
  count = var.ami_id == null ? 1 : 0
  name  = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-${var.instance_arch}"
}

############################################
# PHASE 4 - Network
############################################
module "vpc" {
  source = "./modules/vpc"

  name_prefix = local.name_prefix
  cidr_block  = var.vpc_cidr
  tags        = local.common_tags
}

module "internet_gateway" {
  source = "./modules/internet_gateway"

  name_prefix = local.name_prefix
  vpc_id      = module.vpc.vpc_id
  tags        = local.common_tags
}

module "subnets" {
  source = "./modules/subnets"

  name_prefix     = local.name_prefix
  vpc_id          = module.vpc.vpc_id
  public_subnets  = var.public_subnets
  private_subnets = var.private_subnets
  tags            = local.common_tags
}

module "nat_gateway" {
  source = "./modules/nat_gateway"

  name_prefix    = local.name_prefix
  nat_subnet_ids = local.nat_subnet_ids
  tags           = local.common_tags

  # The NAT Gateway / EIP need the IGW to be attached first.
  depends_on = [module.internet_gateway]
}

module "route_tables" {
  source = "./modules/route_tables"

  name_prefix                    = local.name_prefix
  vpc_id                         = module.vpc.vpc_id
  internet_gateway_id            = module.internet_gateway.internet_gateway_id
  public_subnet_ids              = module.subnets.public_subnet_ids
  private_subnet_ids             = module.subnets.private_subnet_ids
  private_subnet_nat_gateway_ids = local.private_subnet_nat_gateway_ids
  tags                           = local.common_tags
}

############################################
# PHASE 5 - Security Groups
############################################
module "security_groups" {
  source = "./modules/security_groups"

  name_prefix                    = local.name_prefix
  vpc_id                         = module.vpc.vpc_id
  ssh_allowed_cidrs              = var.ssh_allowed_cidrs
  k8s_tools_ssh_cidrs            = local.k8s_tools_is_public ? var.ssh_allowed_cidrs : []
  jenkins_master_http_cidrs      = var.jenkins_master_http_cidrs
  allow_k8s_tools_to_cluster_api = true
  additional_ingress_rules       = var.additional_ingress_rules
  tags                           = local.common_tags
}

############################################
# PHASE 6 - IAM
############################################
module "iam_eks_nodes" {
  source = "./modules/iam_eks_nodes"

  name_prefix       = local.name_prefix
  attach_cni_policy = var.attach_cni_policy_to_node_role
  tags              = local.common_tags
}

module "iam_efs_csi" {
  source = "./modules/iam_efs_csi"

  name_prefix = local.name_prefix
  auth_method = var.efs_csi_auth_method
  # IRSA inputs stay null until the EKS cluster (and its OIDC provider) exists.
  oidc_provider_arn = null
  oidc_provider_url = null
  tags              = local.common_tags
}

############################################
# PHASE 7 - EC2 instances
############################################
module "jenkins_master" {
  source = "./modules/ec2"

  name_prefix                 = local.name_prefix
  instance_name               = "jenkins-master"
  ami_id                      = local.ami_id
  instance_type               = var.jenkins_master_instance_type
  subnet_id                   = local.all_subnet_ids[var.jenkins_master_subnet_key]
  associate_public_ip_address = local.jenkins_master_is_public
  security_group_ids          = [module.security_groups.jenkins_master_sg_id]
  key_name                    = var.key_name
  enable_ssm                  = var.enable_ssm
  root_volume_size            = var.jenkins_master_root_volume_size
  tags                        = local.common_tags
}

module "jenkins_agent" {
  source = "./modules/ec2"

  name_prefix                 = local.name_prefix
  instance_name               = "jenkins-agent"
  ami_id                      = local.ami_id
  instance_type               = var.jenkins_agent_instance_type
  subnet_id                   = local.all_subnet_ids[var.jenkins_agent_subnet_key]
  associate_public_ip_address = local.jenkins_agent_is_public
  security_group_ids          = [module.security_groups.jenkins_agent_sg_id]
  key_name                    = var.key_name
  enable_ssm                  = var.enable_ssm
  root_volume_size            = var.jenkins_agent_root_volume_size
  tags                        = local.common_tags

  # Private instance: needs the NAT route before first boot (dnf / SSM agent).
  depends_on = [module.route_tables]
}

module "k8s_tools" {
  source = "./modules/ec2"

  name_prefix                 = local.name_prefix
  instance_name               = "k8s-tools"
  ami_id                      = local.ami_id
  instance_type               = var.k8s_tools_instance_type
  subnet_id                   = local.all_subnet_ids[var.k8s_tools_subnet_key]
  associate_public_ip_address = local.k8s_tools_is_public
  security_group_ids          = [module.security_groups.k8s_tools_sg_id]
  key_name                    = var.key_name
  enable_ssm                  = var.enable_ssm
  root_volume_size            = var.k8s_tools_root_volume_size
  tags                        = local.common_tags

  # Installs kubectl + Helm only. No cluster, no kubeadm, no workloads.
  user_data = templatefile("${path.module}/templates/k8s-tools-userdata.sh.tftpl", {
    arch                  = local.arch_to_k8s[var.instance_arch]
    kubectl_minor_version = var.eks_kubernetes_version
    helm_version          = var.helm_version
  })

  # Downloads kubectl/Helm on first boot, so the NAT route must exist.
  depends_on = [module.route_tables]
}

############################################
# PHASE 8 - Amazon EFS
############################################
module "efs" {
  source = "./modules/efs"

  name_prefix                   = local.name_prefix
  subnet_ids                    = module.subnets.private_subnet_ids
  security_group_id             = module.security_groups.efs_sg_id
  throughput_mode               = var.efs_throughput_mode
  transition_to_ia              = var.efs_transition_to_ia
  enable_automatic_backups      = var.efs_enable_automatic_backups
  enforce_in_transit_encryption = true
  tags                          = local.common_tags
}

############################################
# PHASE 9 - Amazon EKS  >>> PREPARED, NOT ACTIVE <<<
#
# The EKS module lives in ./modules/eks but is intentionally NOT called.
# Do not uncomment this block without explicit approval.
# Activation steps: see README.md -> "Activating EKS (later)".
############################################
# module "eks" {
#   source = "./modules/eks"
#
#   name_prefix               = local.name_prefix
#   cluster_name              = local.eks_cluster_name
#   kubernetes_version        = var.eks_kubernetes_version
#   private_subnet_ids        = values(module.subnets.private_subnet_ids)
#   cluster_security_group_id = module.security_groups.eks_cluster_sg_id
#   node_security_group_id    = module.security_groups.eks_nodes_sg_id
#   node_role_arn             = module.iam_eks_nodes.role_arn
#
#   node_instance_types = var.eks_node_instance_types
#   node_desired_size   = var.eks_node_desired_size
#   node_min_size       = var.eks_node_min_size
#   node_max_size       = var.eks_node_max_size
#
#   efs_csi_auth_method = var.efs_csi_auth_method
#   efs_csi_role_arn    = module.iam_efs_csi.role_arn
#
#   # Lets the k8s tools machine run kubectl through its SSM role.
#   cluster_admin_principal_arns = compact([module.k8s_tools.iam_role_arn])
#
#   tags = local.common_tags
# }
