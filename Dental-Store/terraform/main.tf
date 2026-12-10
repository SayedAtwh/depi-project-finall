module "vpc" {
  source = "./modules/vpc"

  project_name         = var.project_name
  environment          = var.environment
  vpc_cidr             = var.vpc_cidr
  public_subnet_cidrs  = var.public_subnet_cidrs
  private_subnet_cidrs = var.private_subnet_cidrs
}

data "aws_caller_identity" "current" {}

module "security_groups" {
  source = "./modules/security-groups"

  project_name       = var.project_name
  environment        = var.environment
  vpc_id             = module.vpc.vpc_id
  administrator_cidr = var.administrator_cidr
}

module "iam" {
  source = "./modules/iam"

  project_name       = var.project_name
  environment        = var.environment
  aws_region         = var.aws_region
  account_id         = data.aws_caller_identity.current.account_id
  efs_file_system_id = module.efs.efs_id
}

module "ec2" {
  source = "./modules/ec2"

  project_name                         = var.project_name
  environment                          = var.environment
  ami_id                               = var.ami_id
  bastion_instance_type                = var.bastion_instance_type
  bastion_key_name                     = var.bastion_key_name
  jenkins_master_instance_type         = var.jenkins_master_instance_type
  jenkins_agent_instance_type          = var.jenkins_agent_instance_type
  sonarqube_instance_type              = var.sonarqube_instance_type
  public_subnet_ids                    = module.vpc.public_subnet_ids
  private_subnet_ids                   = module.vpc.private_subnet_ids
  bastion_security_group_id            = module.security_groups.bastion_security_group_id
  jenkins_master_security_group_id     = module.security_groups.jenkins_master_security_group_id
  jenkins_agent_security_group_id      = module.security_groups.jenkins_agent_security_group_id
  sonarqube_security_group_id          = module.security_groups.sonarqube_security_group_id
  bastion_instance_profile_name        = module.iam.bastion_instance_profile_name
  jenkins_master_instance_profile_name = module.iam.jenkins_master_instance_profile_name
  jenkins_agent_instance_profile_name  = module.iam.jenkins_agent_instance_profile_name
  sonarqube_instance_profile_name      = module.iam.sonarqube_instance_profile_name
}

module "eks" {
  source = "./modules/eks"

  project_name                          = var.project_name
  environment                           = var.environment
  private_subnet_ids                    = module.vpc.private_subnet_ids
  cluster_security_group_id             = module.security_groups.eks_cluster_security_group_id
  worker_security_group_id              = module.security_groups.eks_worker_security_group_id
  cluster_version                       = var.eks_cluster_version
  worker_instance_type                  = var.eks_worker_instance_type
  desired_capacity                      = var.eks_desired_capacity
  min_capacity                          = var.eks_min_capacity
  max_capacity                          = var.eks_max_capacity
  node_ssh_key_name                     = var.node_ssh_key_name
  node_remote_access_security_group_ids = []

  # Allow Bastion Host to manage the EKS Cluster
  bastion_role_arn = module.iam.bastion_role_arn
}

module "efs" {
  source = "./modules/efs"

  project_name          = var.project_name
  environment           = var.environment
  private_subnet_ids    = module.vpc.private_subnet_ids
  efs_security_group_id = module.security_groups.efs_security_group_id
}

module "ecr" {
  source = "./modules/ecr"

  project_name           = var.project_name
  environment            = var.environment
  jenkins_agent_role_arn = module.iam.jenkins_agent_role_arn
  eks_node_role_arn      = module.eks.node_role_arn
}

module "eks_addons" {
  source = "./modules/eks-addons"

  project_name            = var.project_name
  environment             = var.environment
  cluster_oidc_issuer_url = module.eks.cluster_oidc_issuer_url
}
