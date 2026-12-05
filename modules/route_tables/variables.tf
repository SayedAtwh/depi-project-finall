variable "name_prefix" {
  description = "Prefix used for resource names."
  type        = string
}

variable "vpc_id" {
  description = "ID of the VPC."
  type        = string
}

variable "internet_gateway_id" {
  description = "Internet Gateway ID used by the public default route."
  type        = string
}

variable "public_subnet_ids" {
  description = "Map of public subnet name => subnet ID."
  type        = map(string)
}

variable "private_subnet_ids" {
  description = "Map of private subnet name => subnet ID."
  type        = map(string)
}

variable "private_subnet_nat_gateway_ids" {
  description = "Map of private subnet name => NAT Gateway ID used by its default route. Keys must match private_subnet_ids."
  type        = map(string)
}

variable "tags" {
  description = "Tags applied to all resources in this module."
  type        = map(string)
  default     = {}
}
