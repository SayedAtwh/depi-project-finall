variable "name_prefix" {
  description = "Prefix used for resource names."
  type        = string
}

variable "nat_subnet_ids" {
  description = "Map of Availability Zone => public subnet ID where a NAT Gateway is placed."
  type        = map(string)

  validation {
    condition     = length(var.nat_subnet_ids) >= 1
    error_message = "At least one public subnet is required for the NAT Gateway."
  }
}

variable "tags" {
  description = "Tags applied to all resources in this module."
  type        = map(string)
  default     = {}
}
