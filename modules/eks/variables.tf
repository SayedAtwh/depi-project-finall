variable "name_prefix" {
  description = "Prefix used for resource names."
  type        = string
}

variable "cluster_name" {
  description = "EKS cluster name."
  type        = string
}

variable "kubernetes_version" {
  description = "Kubernetes version. Check supported versions with: aws eks describe-cluster-versions --region eu-west-3"
  type        = string
}

variable "private_subnet_ids" {
  description = "Private subnet IDs (at least two AZs) for the control plane ENIs and the nodes."
  type        = list(string)

  validation {
    condition     = length(var.private_subnet_ids) >= 2
    error_message = "EKS needs subnets in at least two Availability Zones."
  }
}

variable "cluster_security_group_id" {
  description = "Additional security group for the control plane (from the security_groups module)."
  type        = string
}

variable "node_security_group_id" {
  description = "Security group for worker nodes (from the security_groups module)."
  type        = string
}

variable "node_role_arn" {
  description = "IAM role ARN for worker nodes (from the iam_eks_nodes module)."
  type        = string
}

variable "endpoint_public_access" {
  description = "Expose the Kubernetes API publicly (restricted by endpoint_public_access_cidrs)."
  type        = bool
  default     = false
}

variable "endpoint_public_access_cidrs" {
  description = "CIDRs allowed to reach the public API endpoint when it is enabled."
  type        = list(string)
  default     = []

  validation {
    condition     = !contains(var.endpoint_public_access_cidrs, "0.0.0.0/0")
    error_message = "Do not open the EKS public endpoint to 0.0.0.0/0."
  }
}

variable "enabled_cluster_log_types" {
  description = "Control plane log types sent to CloudWatch (extra cost)."
  type        = list(string)
  default     = ["api", "audit", "authenticator"]
}

variable "node_instance_types" {
  description = "Instance types for the managed node group."
  type        = list(string)
  default     = ["t3.medium"]
}

variable "node_ami_type" {
  description = "EKS AMI type, e.g. AL2023_x86_64_STANDARD or AL2023_ARM_64_STANDARD."
  type        = string
  default     = "AL2023_x86_64_STANDARD"
}

variable "node_capacity_type" {
  description = "ON_DEMAND or SPOT."
  type        = string
  default     = "ON_DEMAND"
}

variable "node_desired_size" {
  description = "Desired number of worker nodes."
  type        = number
  default     = 2
}

variable "node_min_size" {
  description = "Minimum number of worker nodes."
  type        = number
  default     = 2
}

variable "node_max_size" {
  description = "Maximum number of worker nodes."
  type        = number
  default     = 3

  validation {
    condition     = var.node_max_size >= 1
    error_message = "node_max_size must be at least 1."
  }
}

variable "node_disk_size" {
  description = "Root volume size of each node (GiB)."
  type        = number
  default     = 30
}

variable "node_labels" {
  description = "Kubernetes labels applied to the nodes."
  type        = map(string)
  default     = {}
}

variable "addon_versions" {
  description = "Optional pinned add-on versions keyed by add-on name. Missing = EKS default version."
  type        = map(string)
  default     = {}
}

variable "enable_efs_csi_addon" {
  description = "Install the aws-efs-csi-driver managed add-on."
  type        = bool
  default     = true
}

variable "efs_csi_auth_method" {
  description = "pod_identity or irsa - must match the iam_efs_csi module."
  type        = string
  default     = "pod_identity"

  validation {
    condition     = contains(["pod_identity", "irsa"], var.efs_csi_auth_method)
    error_message = "efs_csi_auth_method must be pod_identity or irsa."
  }
}

variable "efs_csi_role_arn" {
  description = "IAM role ARN for the EFS CSI driver (from the iam_efs_csi module)."
  type        = string
  default     = null
}

variable "cluster_admin_principal_arns" {
  description = "IAM role/user ARNs granted cluster-admin through EKS access entries (e.g. the k8s tools EC2 role)."
  type        = list(string)
  default     = []
}

variable "tags" {
  description = "Tags applied to all resources in this module."
  type        = map(string)
  default     = {}
}
