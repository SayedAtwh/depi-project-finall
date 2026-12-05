variable "name_prefix" {
  description = "Prefix used for resource names."
  type        = string
}

variable "attach_cni_policy" {
  description = "Attach AmazonEKS_CNI_Policy to the node role. Set false when the VPC CNI uses its own IRSA/Pod Identity role."
  type        = bool
  default     = true
}

variable "additional_policy_arns" {
  description = "Extra managed policy ARNs to attach, keyed by a static name (e.g. { ssm = \"arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore\" })."
  type        = map(string)
  default     = {}
}

variable "tags" {
  description = "Tags applied to all resources in this module."
  type        = map(string)
  default     = {}
}
