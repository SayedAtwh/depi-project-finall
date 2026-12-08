variable "project_name" {
  type = string
}

variable "environment" {
  type = string
}

variable "bastion_role_arn" {
  description = "IAM Role ARN used by Bastion to access EKS"
  type        = string
}

variable "private_subnet_ids" {
  type = list(string)
}

variable "cluster_security_group_id" {
  type = string
}

variable "worker_security_group_id" {
  description = "Reserved for worker launch configuration."
  type        = string
}

variable "cluster_version" {
  type    = string
  default = null
}

variable "worker_instance_type" {
  type    = string
  default = "t3.medium"
}

variable "desired_capacity" {
  type    = number
  default = 2
}

variable "min_capacity" {
  type    = number
  default = 2
}

variable "max_capacity" {
  type    = number
  default = 4
}

variable "node_ssh_key_name" {
  description = "Optional EC2 key pair name for node remote access."
  type        = string
  default     = null
}

variable "node_remote_access_security_group_ids" {
  description = "Security groups allowed to SSH to nodes when node SSH is configured."
  type        = list(string)
  default     = []
}
