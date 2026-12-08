variable "project_name" {
  type = string
}

variable "environment" {
  type = string
}

variable "ami_id" {
  description = "Optional Amazon Linux 2023 AMI ID. When null, the latest SSM AMI is used."
  type        = string
  default     = null
}

variable "bastion_instance_type" {
  type    = string
  default = "c7i-flex.large"
}

variable "bastion_key_name" {
  description = "Optional EC2 key pair name for the bastion host."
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

variable "public_subnet_ids" {
  type = list(string)
}

variable "private_subnet_ids" {
  type = list(string)
}

variable "bastion_security_group_id" {
  type = string
}

variable "jenkins_master_security_group_id" {
  type = string
}

variable "jenkins_agent_security_group_id" {
  type = string
}

variable "sonarqube_security_group_id" {
  type = string
}

variable "bastion_instance_profile_name" {
  type = string
}

variable "jenkins_master_instance_profile_name" {
  type = string
}

variable "jenkins_agent_instance_profile_name" {
  type = string
}

variable "sonarqube_instance_profile_name" {
  type = string
}
