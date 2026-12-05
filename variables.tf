############################################
# General / safety
############################################
variable "project_name" {
  description = "Project prefix used in every resource name."
  type        = string
  default     = "terraform-platform"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{2,30}$", var.project_name))
    error_message = "project_name: lowercase letters, digits and hyphens, 3-31 chars."
  }
}

variable "environment" {
  description = "Environment name (dev, staging, prod...)."
  type        = string
  default     = "dev"

  validation {
    condition     = can(regex("^[a-z0-9-]{2,12}$", var.environment))
    error_message = "environment: lowercase letters, digits and hyphens, 2-12 chars."
  }
}

variable "aws_region" {
  description = "AWS region. Locked to Europe (Paris)."
  type        = string
  default     = "eu-west-3"

  validation {
    condition     = var.aws_region == "eu-west-3"
    error_message = "This project may only be deployed to eu-west-3 (Paris)."
  }
}

variable "aws_profile" {
  description = "Optional AWS CLI named profile. null = default credential chain."
  type        = string
  default     = null
}

variable "allowed_account_ids" {
  description = "AWS account IDs Terraform is allowed to operate on. Strongly recommended."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for id in var.allowed_account_ids : can(regex("^[0-9]{12}$", id))])
    error_message = "allowed_account_ids must contain 12-digit AWS account IDs."
  }
}

variable "additional_tags" {
  description = "Extra tags merged into the common tags."
  type        = map(string)
  default     = {}
}

############################################
# Network
############################################
variable "vpc_cidr" {
  description = "VPC CIDR. Confirm it does not overlap existing VPCs / VPNs / peering."
  type        = string
  default     = "10.20.0.0/16"

  validation {
    condition     = can(cidrhost(var.vpc_cidr, 0)) && tonumber(split("/", var.vpc_cidr)[1]) <= 24
    error_message = "vpc_cidr must be a valid IPv4 CIDR between /16 and /24."
  }
}

variable "public_subnets" {
  description = "Exactly 3 public subnets keyed by name."
  type = map(object({
    cidr_block        = string
    availability_zone = string
  }))
  default = {
    "public-a" = { cidr_block = "10.20.0.0/24", availability_zone = "eu-west-3a" }
    "public-b" = { cidr_block = "10.20.1.0/24", availability_zone = "eu-west-3b" }
    "public-c" = { cidr_block = "10.20.2.0/24", availability_zone = "eu-west-3c" }
  }

  validation {
    condition     = length(var.public_subnets) == 3
    error_message = "Exactly 3 public subnets are required."
  }

  validation {
    condition     = alltrue([for s in values(var.public_subnets) : startswith(s.availability_zone, "eu-west-3")])
    error_message = "All public subnets must be in eu-west-3 Availability Zones."
  }

  validation {
    condition = alltrue([
      for s in values(var.public_subnets) :
      can(cidrhost(s.cidr_block, 0))
      && tonumber(split("/", s.cidr_block)[1]) >= tonumber(split("/", var.vpc_cidr)[1])
      && cidrsubnet("${split("/", s.cidr_block)[0]}/${split("/", var.vpc_cidr)[1]}", 0, 0) == cidrsubnet(var.vpc_cidr, 0, 0)
    ])
    error_message = "Every public subnet CIDR must be valid and inside vpc_cidr."
  }
}

variable "private_subnets" {
  description = "Exactly 2 private subnets keyed by name, in two different AZs (needed by EKS and EFS)."
  type = map(object({
    cidr_block        = string
    availability_zone = string
  }))
  default = {
    # /20 = 4091 usable IPs each: VPC CNI gives every pod a VPC IP.
    "private-a" = { cidr_block = "10.20.16.0/20", availability_zone = "eu-west-3a" }
    "private-b" = { cidr_block = "10.20.32.0/20", availability_zone = "eu-west-3b" }
  }

  validation {
    condition     = length(var.private_subnets) == 2
    error_message = "Exactly 2 private subnets are required."
  }

  validation {
    condition     = length(distinct([for s in values(var.private_subnets) : s.availability_zone])) == length(var.private_subnets)
    error_message = "Private subnets must be in different Availability Zones (EFS: one mount target per AZ)."
  }

  validation {
    condition     = alltrue([for s in values(var.private_subnets) : startswith(s.availability_zone, "eu-west-3")])
    error_message = "All private subnets must be in eu-west-3 Availability Zones."
  }

  validation {
    condition = alltrue([
      for s in values(var.private_subnets) :
      can(cidrhost(s.cidr_block, 0))
      && tonumber(split("/", s.cidr_block)[1]) >= tonumber(split("/", var.vpc_cidr)[1])
      && cidrsubnet("${split("/", s.cidr_block)[0]}/${split("/", var.vpc_cidr)[1]}", 0, 0) == cidrsubnet(var.vpc_cidr, 0, 0)
    ])
    error_message = "Every private subnet CIDR must be valid and inside vpc_cidr."
  }
}

variable "nat_gateway_mode" {
  description = "single = one NAT Gateway (cheaper, single-AZ dependency). per_az = one NAT per private-subnet AZ (HA, higher cost)."
  type        = string
  default     = "single"

  validation {
    condition     = contains(["single", "per_az"], var.nat_gateway_mode)
    error_message = "nat_gateway_mode must be single or per_az."
  }
}

variable "nat_public_subnet_key" {
  description = "Public subnet (key of public_subnets) that hosts the NAT Gateway in single mode."
  type        = string
  default     = "public-a"
}

############################################
# Security groups
############################################
variable "ssh_allowed_cidrs" {
  description = "Admin CIDRs allowed to SSH (e.g. [\"203.0.113.10/32\"]). Empty = no SSH from the internet. 0.0.0.0/0 is rejected."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for c in var.ssh_allowed_cidrs : can(cidrhost(c, 0)) && c != "0.0.0.0/0"])
    error_message = "ssh_allowed_cidrs must be valid CIDRs and must not include 0.0.0.0/0."
  }
}

variable "jenkins_master_http_cidrs" {
  description = "CIDRs allowed to reach the Jenkins Master on TCP 80. Empty = HTTP closed."
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "additional_ingress_rules" {
  description = "Future extra ingress rules (see modules/security_groups/variables.tf for the format)."
  type = map(object({
    security_group        = string
    description           = string
    protocol              = optional(string, "tcp")
    from_port             = optional(number)
    to_port               = optional(number)
    cidr_ipv4             = optional(string)
    source_security_group = optional(string)
  }))
  default = {}
}

############################################
# IAM
############################################
variable "attach_cni_policy_to_node_role" {
  description = "Attach AmazonEKS_CNI_Policy to the node role (simple default). Set false if the VPC CNI gets its own role."
  type        = bool
  default     = true
}

variable "efs_csi_auth_method" {
  description = "EFS CSI driver authentication: pod_identity (recommended, no OIDC needed) or irsa."
  type        = string
  default     = "pod_identity"

  validation {
    condition     = contains(["pod_identity", "irsa"], var.efs_csi_auth_method)
    error_message = "efs_csi_auth_method must be pod_identity or irsa."
  }
}

############################################
# EC2
############################################
variable "instance_arch" {
  description = "CPU architecture for the AMI lookup: x86_64 or arm64 (Graviton). Instance types must match."
  type        = string
  default     = "x86_64"

  validation {
    condition     = contains(["x86_64", "arm64"], var.instance_arch)
    error_message = "instance_arch must be x86_64 or arm64."
  }
}

variable "ami_id" {
  description = "Optional explicit AMI ID (must exist in eu-west-3). null = latest Amazon Linux 2023 from SSM."
  type        = string
  default     = null

  validation {
    condition     = var.ami_id == null || can(regex("^ami-[0-9a-f]{8,17}$", var.ami_id))
    error_message = "ami_id must look like ami-xxxxxxxx."
  }
}

variable "key_name" {
  description = "Existing EC2 key pair name in eu-west-3. null = no key pair (access through SSM)."
  type        = string
  default     = null
}

variable "enable_ssm" {
  description = "Give each instance an IAM role with AmazonSSMManagedInstanceCore (Session Manager access)."
  type        = bool
  default     = true
}

variable "jenkins_master_instance_type" {
  description = "Instance type for the Jenkins Master."
  type        = string
  default     = "t3.micro"
}

variable "jenkins_agent_instance_type" {
  description = "Instance type for the Jenkins Agent."
  type        = string
  default     = "t3.micro"
}

variable "k8s_tools_instance_type" {
  description = "Instance type for the Kubernetes tools machine."
  type        = string
  default     = "t3.micro"
}

variable "jenkins_master_subnet_key" {
  description = "Subnet key for the Jenkins Master (public subnet => gets a public IP)."
  type        = string
  default     = "public-a"
}

variable "jenkins_agent_subnet_key" {
  description = "Subnet key for the Jenkins Agent."
  type        = string
  default     = "private-a"
}

variable "k8s_tools_subnet_key" {
  description = "Subnet key for the k8s tools machine. Use a public-* key to reach it by SSH instead of SSM."
  type        = string
  default     = "private-b"
}

variable "jenkins_master_root_volume_size" {
  description = "Root gp3 volume size (GiB) for the Jenkins Master."
  type        = number
  default     = 30
}

variable "jenkins_agent_root_volume_size" {
  description = "Root gp3 volume size (GiB) for the Jenkins Agent."
  type        = number
  default     = 30
}

variable "k8s_tools_root_volume_size" {
  description = "Root gp3 volume size (GiB) for the k8s tools machine."
  type        = number
  default     = 20
}

variable "helm_version" {
  description = "Helm release installed on the k8s tools machine (checksum-verified)."
  type        = string
  default     = "v3.19.0"
}

############################################
# EFS
############################################
variable "efs_throughput_mode" {
  description = "EFS throughput mode: elastic, bursting or provisioned."
  type        = string
  default     = "elastic"
}

variable "efs_transition_to_ia" {
  description = "Lifecycle transition to Infrequent Access (e.g. AFTER_30_DAYS). null = disabled."
  type        = string
  default     = "AFTER_30_DAYS"
}

variable "efs_enable_automatic_backups" {
  description = "Enable EFS automatic backups (extra cost)."
  type        = bool
  default     = false
}

############################################
# EKS (used now only for kubectl version + naming; cluster is NOT created)
############################################
variable "eks_cluster_name" {
  description = "Future EKS cluster name. null = <project>-<env>-eks."
  type        = string
  default     = null
}

variable "eks_kubernetes_version" {
  description = "Future EKS Kubernetes minor version (also selects the kubectl version on the tools machine)."
  type        = string
  default     = "1.34"

  validation {
    condition     = can(regex("^1\\.[0-9]{2}$", var.eks_kubernetes_version))
    error_message = "eks_kubernetes_version must look like 1.34."
  }
}

variable "eks_node_instance_types" {
  description = "Future EKS node instance types."
  type        = list(string)
  default     = ["t3.medium"]
}

variable "eks_node_desired_size" {
  description = "Future EKS desired node count."
  type        = number
  default     = 2
}

variable "eks_node_min_size" {
  description = "Future EKS minimum node count."
  type        = number
  default     = 2
}

variable "eks_node_max_size" {
  description = "Future EKS maximum node count."
  type        = number
  default     = 3
}

