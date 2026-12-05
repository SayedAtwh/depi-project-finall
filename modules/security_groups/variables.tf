variable "name_prefix" {
  description = "Prefix used for resource names."
  type        = string
}

variable "vpc_id" {
  description = "ID of the VPC."
  type        = string
}

variable "ssh_allowed_cidrs" {
  description = "CIDRs allowed to SSH (TCP 22) to the Jenkins Master. Empty list = no SSH from outside."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for c in var.ssh_allowed_cidrs : can(cidrhost(c, 0)) && c != "0.0.0.0/0"])
    error_message = "ssh_allowed_cidrs must be valid IPv4 CIDRs and must not contain 0.0.0.0/0."
  }
}

variable "k8s_tools_ssh_cidrs" {
  description = "CIDRs allowed to SSH to the Kubernetes tools machine (only meaningful when it is in a public subnet)."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for c in var.k8s_tools_ssh_cidrs : can(cidrhost(c, 0)) && c != "0.0.0.0/0"])
    error_message = "k8s_tools_ssh_cidrs must be valid IPv4 CIDRs and must not contain 0.0.0.0/0."
  }
}

variable "jenkins_master_http_cidrs" {
  description = "CIDRs allowed to reach the Jenkins Master on HTTP (TCP 80). Empty list = HTTP closed."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for c in var.jenkins_master_http_cidrs : can(cidrhost(c, 0))])
    error_message = "jenkins_master_http_cidrs must be valid IPv4 CIDRs."
  }
}

variable "allow_k8s_tools_to_cluster_api" {
  description = "Allow the k8s tools machine to reach the (future) EKS private API endpoint on 443."
  type        = bool
  default     = true
}

variable "additional_ingress_rules" {
  description = <<-EOT
    Extra ingress rules for future ports, keyed by a unique name.
    security_group: one of eks_cluster, eks_nodes, jenkins_master, jenkins_agent, k8s_tools, efs.
    Set exactly one of cidr_ipv4 or source_security_group (same key names as above).
  EOT
  type = map(object({
    security_group        = string
    description           = string
    protocol              = optional(string, "tcp")
    from_port             = optional(number)
    to_port               = optional(number)
    cidr_ipv4             = optional(string)
    source_security_group = optional(string)
  }))
  default = {}

  validation {
    condition = alltrue([
      for r in values(var.additional_ingress_rules) :
      contains(["eks_cluster", "eks_nodes", "jenkins_master", "jenkins_agent", "k8s_tools", "efs"], r.security_group)
      && ((r.cidr_ipv4 == null) != (r.source_security_group == null))
    ])
    error_message = "Each additional rule needs a valid security_group key and exactly one of cidr_ipv4 or source_security_group."
  }

  validation {
    condition = alltrue([
      for r in values(var.additional_ingress_rules) :
      !(r.cidr_ipv4 == "0.0.0.0/0" && (r.protocol == "-1" || (r.protocol == "tcp" && coalesce(r.from_port, -1) <= 22 && coalesce(r.to_port, -1) >= 22)))
    ])
    error_message = "Additional rules must not open SSH (22) to 0.0.0.0/0."
  }
}

variable "tags" {
  description = "Tags applied to all resources in this module."
  type        = map(string)
  default     = {}
}
