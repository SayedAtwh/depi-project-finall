variable "project_name" {
  type = string
}

variable "environment" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "administrator_cidr" {
  description = "Administrator public IP CIDR allowed to access the bastion."
  type        = string

  validation {
    condition     = can(cidrhost(var.administrator_cidr, 0))
    error_message = "administrator_cidr must be a valid CIDR block."
  }
}
