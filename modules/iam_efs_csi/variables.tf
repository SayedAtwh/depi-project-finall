variable "name_prefix" {
  description = "Prefix used for resource names."
  type        = string
}

variable "auth_method" {
  description = "How the EFS CSI driver authenticates to AWS: pod_identity (recommended) or irsa."
  type        = string
  default     = "pod_identity"

  validation {
    condition     = contains(["pod_identity", "irsa"], var.auth_method)
    error_message = "auth_method must be pod_identity or irsa."
  }
}

variable "oidc_provider_arn" {
  description = "IRSA only: ARN of the EKS cluster IAM OIDC provider. Leave null until the cluster exists."
  type        = string
  default     = null
}

variable "oidc_provider_url" {
  description = "IRSA only: issuer URL of the EKS cluster OIDC provider (https://oidc.eks...)."
  type        = string
  default     = null
}

variable "namespace" {
  description = "Kubernetes namespace of the EFS CSI driver service accounts."
  type        = string
  default     = "kube-system"
}

variable "service_accounts" {
  description = "IRSA only: service accounts allowed to assume the role."
  type        = list(string)
  default     = ["efs-csi-controller-sa", "efs-csi-node-sa"]
}

variable "tags" {
  description = "Tags applied to all resources in this module."
  type        = map(string)
  default     = {}
}
