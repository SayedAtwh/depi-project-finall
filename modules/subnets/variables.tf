variable "name_prefix" {
  description = "Prefix used for resource names."
  type        = string
}

variable "vpc_id" {
  description = "ID of the VPC."
  type        = string
}

variable "public_subnets" {
  description = "Public subnets keyed by a short name (e.g. public-a)."
  type = map(object({
    cidr_block        = string
    availability_zone = string
  }))
}

variable "private_subnets" {
  description = "Private subnets keyed by a short name (e.g. private-a)."
  type = map(object({
    cidr_block        = string
    availability_zone = string
  }))
}

variable "public_map_public_ip_on_launch" {
  description = "Auto-assign public IPv4 addresses to instances launched in public subnets."
  type        = bool
  default     = true
}

variable "tags" {
  description = "Tags applied to all resources in this module."
  type        = map(string)
  default     = {}
}
