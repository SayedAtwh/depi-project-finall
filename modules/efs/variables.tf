variable "name_prefix" {
  description = "Prefix used for resource names."
  type        = string
}

variable "subnet_ids" {
  description = "Map of subnet name => subnet ID for mount targets (one subnet per AZ)."
  type        = map(string)
}

variable "security_group_id" {
  description = "Security group attached to the mount targets."
  type        = string
}

variable "kms_key_id" {
  description = "KMS key ARN for encryption at rest. null = AWS managed key (aws/elasticfilesystem)."
  type        = string
  default     = null
}

variable "performance_mode" {
  description = "generalPurpose or maxIO."
  type        = string
  default     = "generalPurpose"

  validation {
    condition     = contains(["generalPurpose", "maxIO"], var.performance_mode)
    error_message = "performance_mode must be generalPurpose or maxIO."
  }
}

variable "throughput_mode" {
  description = "elastic (pay per use, recommended), bursting, or provisioned."
  type        = string
  default     = "elastic"

  validation {
    condition     = contains(["elastic", "bursting", "provisioned"], var.throughput_mode)
    error_message = "throughput_mode must be elastic, bursting or provisioned."
  }
}

variable "provisioned_throughput_in_mibps" {
  description = "Only used when throughput_mode = provisioned."
  type        = number
  default     = null
}

variable "transition_to_ia" {
  description = "Move files to Infrequent Access after this period (e.g. AFTER_30_DAYS). null = disabled."
  type        = string
  default     = "AFTER_30_DAYS"
}

variable "transition_to_primary_storage_class" {
  description = "Move files back to Standard on access (AFTER_1_ACCESS). null = disabled."
  type        = string
  default     = "AFTER_1_ACCESS"
}

variable "enable_automatic_backups" {
  description = "Enable AWS Backup automatic backups for this file system (extra cost)."
  type        = bool
  default     = false
}

variable "enforce_in_transit_encryption" {
  description = "Attach a file system policy that denies non-TLS NFS clients."
  type        = bool
  default     = true
}

variable "tags" {
  description = "Tags applied to all resources in this module."
  type        = map(string)
  default     = {}
}
