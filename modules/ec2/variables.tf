variable "name_prefix" {
  description = "Prefix used for resource names."
  type        = string
}

variable "instance_name" {
  description = "Short role name of the instance (e.g. jenkins-master)."
  type        = string
}

variable "ami_id" {
  description = "AMI ID - must be an AMI that exists in eu-west-3."
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type."
  type        = string
}

variable "subnet_id" {
  description = "Subnet ID to launch the instance in."
  type        = string
}

variable "security_group_ids" {
  description = "Security group IDs attached to the instance."
  type        = list(string)
}

variable "key_name" {
  description = "Existing EC2 key pair name in eu-west-3. null = no key pair (use SSM)."
  type        = string
  default     = null
}

variable "associate_public_ip_address" {
  description = "Assign a public IPv4 address (only for instances in public subnets)."
  type        = bool
  default     = false
}

variable "enable_ssm" {
  description = "Create an instance profile with AmazonSSMManagedInstanceCore for Session Manager access."
  type        = bool
  default     = true
}

variable "iam_instance_profile" {
  description = "Existing instance profile name, used only when enable_ssm = false."
  type        = string
  default     = null
}

variable "user_data" {
  description = "Cloud-init / shell user data."
  type        = string
  default     = null
}

variable "root_volume_size" {
  description = "Root gp3 volume size (GiB)."
  type        = number
  default     = 30
}

variable "root_volume_iops" {
  description = "gp3 IOPS (3000 is the gp3 baseline)."
  type        = number
  default     = 3000
}

variable "root_volume_throughput" {
  description = "gp3 throughput in MiB/s (125 is the gp3 baseline)."
  type        = number
  default     = 125
}

variable "kms_key_id" {
  description = "KMS key ARN for EBS encryption. null = AWS managed key (aws/ebs)."
  type        = string
  default     = null
}

variable "imds_hop_limit" {
  description = "IMDSv2 PUT response hop limit (use 2 if containers on the host need IMDS)."
  type        = number
  default     = 1
}

variable "detailed_monitoring" {
  description = "Enable 1-minute CloudWatch detailed monitoring (extra cost)."
  type        = bool
  default     = false
}

variable "termination_protection" {
  description = "Enable EC2 termination protection."
  type        = bool
  default     = false
}

variable "tags" {
  description = "Tags applied to all resources in this module."
  type        = map(string)
  default     = {}
}
