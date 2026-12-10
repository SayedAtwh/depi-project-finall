variable "aws_region" {
  description = "AWS region in which all resources are deployed."
  type        = string
  default     = "eu-west-1"
}

variable "project_name" {
  description = "Project name used for resource naming and tags."
  type        = string
  default     = "dental-store"
}

variable "environment" {
  description = "Deployment environment name."
  type        = string
  default     = "dev"
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC."
  type        = string
  default     = "10.20.0.0/16"
}

variable "public_subnet_cidrs" {
  description = "CIDR blocks for the two public subnets."
  type        = list(string)
  default     = ["10.20.0.0/24", "10.20.1.0/24"]
}

variable "private_subnet_cidrs" {
  description = "CIDR blocks for the two private subnets."
  type        = list(string)
  default     = ["10.20.10.0/24", "10.20.11.0/24"]
}

variable "administrator_cidr" {
  description = "Administrator public IP CIDR allowed SSH access to the bastion."
  type        = string
  default     = "0.0.0.0/0"

  validation {
    condition     = can(cidrhost(var.administrator_cidr, 0))
    error_message = "administrator_cidr must be a valid IPv4 CIDR block."
  }
}

variable "ami_id" {
  description = "Optional Amazon Linux 2023 AMI ID. Null uses the latest SSM parameter."
  type        = string
  default     = null
}

variable "bastion_instance_type" {
  type    = string
  default = "c7i-flex.large"
}

variable "bastion_key_name" {
  description = "Optional EC2 key pair name for SSH access to the bastion."
  type        = string
  default     = null
}

variable "jenkins_master_instance_type" {
  type    = string
  default = "t3.small"
}

variable "jenkins_agent_instance_type" {
  type    = string
  default = "t3.small"
}

variable "sonarqube_instance_type" {
  type    = string
  default = "t3.small"
}

variable "eks_cluster_version" {
  type    = string
  default = null
}

variable "eks_worker_instance_type" {
  type    = string
  default = "c7i-flex.large"
}

variable "eks_desired_capacity" {
  type    = number
  default = 2

  validation {
    condition     = var.eks_desired_capacity >= 2
    error_message = "eks_desired_capacity must be at least 2."
  }
}

variable "eks_min_capacity" {
  type    = number
  default = 2

  validation {
    condition     = var.eks_min_capacity >= 2
    error_message = "eks_min_capacity must be at least 2."
  }
}

variable "eks_max_capacity" {
  type    = number
  default = 4

  validation {
    condition     = var.eks_max_capacity >= var.eks_desired_capacity
    error_message = "eks_max_capacity must be greater than or equal to eks_desired_capacity."
  }
}

variable "node_ssh_key_name" {
  type    = string
  default = null
}
