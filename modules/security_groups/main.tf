############################################
# Security Groups (no inline rules; rules are separate resources)
############################################
locals {
  security_groups = {
    eks_cluster    = "Additional SG for the EKS control plane ENIs"
    eks_nodes      = "EKS worker nodes"
    jenkins_master = "Jenkins Master EC2"
    jenkins_agent  = "Jenkins Agent EC2"
    k8s_tools      = "Kubernetes tools (kubectl/Helm) EC2"
    efs            = "EFS mount targets - NFS from EKS worker nodes only"
  }

  # ---------------- Fixed ingress rules ----------------
  base_ingress = {
    # EKS control plane <- worker nodes (kubelet -> API server)
    eks_cluster_https_from_nodes = {
      sg          = "eks_cluster", protocol = "tcp", from_port = 443, to_port = 443
      cidr_ipv4   = null, source_sg = "eks_nodes"
      description = "Kubernetes API from worker nodes"
    }

    # Worker nodes <-> worker nodes (pod-to-pod, CoreDNS, etc.)
    eks_nodes_self_all = {
      sg          = "eks_nodes", protocol = "-1", from_port = null, to_port = null
      cidr_ipv4   = null, source_sg = "eks_nodes"
      description = "Node-to-node traffic"
    }

    # Worker nodes <- control plane (webhooks, kubelet 10250, metrics)
    eks_nodes_https_from_cluster = {
      sg          = "eks_nodes", protocol = "tcp", from_port = 443, to_port = 443
      cidr_ipv4   = null, source_sg = "eks_cluster"
      description = "HTTPS from EKS control plane (webhooks)"
    }
    eks_nodes_ephemeral_from_cluster = {
      sg          = "eks_nodes", protocol = "tcp", from_port = 1025, to_port = 65535
      cidr_ipv4   = null, source_sg = "eks_cluster"
      description = "Kubelet and extension API traffic from EKS control plane"
    }

    # Jenkins Agent <- Jenkins Master (SSH-based agent launch)
    jenkins_agent_ssh_from_master = {
      sg          = "jenkins_agent", protocol = "tcp", from_port = 22, to_port = 22
      cidr_ipv4   = null, source_sg = "jenkins_master"
      description = "SSH from Jenkins Master"
    }

    # EFS <- worker nodes only (NFS)
    efs_nfs_from_nodes = {
      sg          = "efs", protocol = "tcp", from_port = 2049, to_port = 2049
      cidr_ipv4   = null, source_sg = "eks_nodes"
      description = "NFS from EKS worker nodes only"
    }
  }

  tools_to_cluster_ingress = {
    for k, v in {
      eks_cluster_https_from_k8s_tools = {
        sg          = "eks_cluster", protocol = "tcp", from_port = 443, to_port = 443
        cidr_ipv4   = null, source_sg = "k8s_tools"
        description = "Kubernetes API (private endpoint) from k8s tools machine"
      }
    } : k => v if var.allow_k8s_tools_to_cluster_api
  }

  # ---------------- CIDR-based ingress rules ----------------
  jenkins_master_ssh = {
    for c in var.ssh_allowed_cidrs : "jenkins_master_ssh_${c}" => {
      sg          = "jenkins_master", protocol = "tcp", from_port = 22, to_port = 22
      cidr_ipv4   = c, source_sg = null
      description = "SSH from allowed admin CIDR"
    }
  }

  jenkins_master_http = {
    for c in var.jenkins_master_http_cidrs : "jenkins_master_http_${c}" => {
      sg          = "jenkins_master", protocol = "tcp", from_port = 80, to_port = 80
      cidr_ipv4   = c, source_sg = null
      description = "HTTP to Jenkins Master"
    }
  }

  k8s_tools_ssh = {
    for c in var.k8s_tools_ssh_cidrs : "k8s_tools_ssh_${c}" => {
      sg          = "k8s_tools", protocol = "tcp", from_port = 22, to_port = 22
      cidr_ipv4   = c, source_sg = null
      description = "SSH from allowed admin CIDR"
    }
  }

  # ---------------- User-defined extra ingress rules ----------------
  additional_ingress = {
    for k, r in var.additional_ingress_rules : "extra_${k}" => {
      sg          = r.security_group
      protocol    = r.protocol
      from_port   = r.protocol == "-1" ? null : r.from_port
      to_port     = r.protocol == "-1" ? null : r.to_port
      cidr_ipv4   = r.cidr_ipv4
      source_sg   = r.source_security_group
      description = r.description
    }
  }

  ingress_rules = merge(
    local.base_ingress,
    local.tools_to_cluster_ingress,
    local.jenkins_master_ssh,
    local.jenkins_master_http,
    local.k8s_tools_ssh,
    local.additional_ingress,
  )

  # ---------------- Egress rules ----------------
  # EFS has no egress rule on purpose (NFS is stateful; responses are allowed).
  egress_rules = {
    eks_cluster_https_to_nodes = {
      sg          = "eks_cluster", protocol = "tcp", from_port = 443, to_port = 443
      cidr_ipv4   = null, dest_sg = "eks_nodes"
      description = "Control plane to node webhooks"
    }
    eks_cluster_ephemeral_to_nodes = {
      sg          = "eks_cluster", protocol = "tcp", from_port = 1025, to_port = 65535
      cidr_ipv4   = null, dest_sg = "eks_nodes"
      description = "Control plane to kubelet / extension APIs"
    }
    eks_nodes_all_out = {
      sg          = "eks_nodes", protocol = "-1", from_port = null, to_port = null
      cidr_ipv4   = "0.0.0.0/0", dest_sg = null
      description = "Nodes outbound (image pulls, AWS APIs via NAT)"
    }
    jenkins_master_all_out = {
      sg          = "jenkins_master", protocol = "-1", from_port = null, to_port = null
      cidr_ipv4   = "0.0.0.0/0", dest_sg = null
      description = "Outbound (package repos, plugins, agents)"
    }
    jenkins_agent_all_out = {
      sg          = "jenkins_agent", protocol = "-1", from_port = null, to_port = null
      cidr_ipv4   = "0.0.0.0/0", dest_sg = null
      description = "Outbound via NAT (package repos, registries, SSM)"
    }
    k8s_tools_all_out = {
      sg          = "k8s_tools", protocol = "-1", from_port = null, to_port = null
      cidr_ipv4   = "0.0.0.0/0", dest_sg = null
      description = "Outbound via NAT (EKS API, Helm repos, SSM)"
    }
  }
}

resource "aws_security_group" "this" {
  for_each = local.security_groups

  name        = "${var.name_prefix}-${replace(each.key, "_", "-")}-sg"
  description = each.value
  vpc_id      = var.vpc_id

  # Note: no kubernetes.io/cluster/<name> tag here. EKS already puts that tag on the
  # cluster primary SG, which is also attached to the nodes; a second tagged SG on the
  # same ENI breaks the AWS Load Balancer Controller.
  tags = merge(var.tags, {
    Name = "${var.name_prefix}-${replace(each.key, "_", "-")}-sg"
  })
}

resource "aws_vpc_security_group_ingress_rule" "this" {
  for_each = local.ingress_rules

  security_group_id            = aws_security_group.this[each.value.sg].id
  description                  = each.value.description
  ip_protocol                  = each.value.protocol
  from_port                    = each.value.protocol == "-1" ? null : each.value.from_port
  to_port                      = each.value.protocol == "-1" ? null : each.value.to_port
  cidr_ipv4                    = each.value.cidr_ipv4
  referenced_security_group_id = each.value.source_sg == null ? null : aws_security_group.this[each.value.source_sg].id

  tags = merge(var.tags, { Name = "${var.name_prefix}-${each.key}" })
}

resource "aws_vpc_security_group_egress_rule" "this" {
  for_each = local.egress_rules

  security_group_id            = aws_security_group.this[each.value.sg].id
  description                  = each.value.description
  ip_protocol                  = each.value.protocol
  from_port                    = each.value.protocol == "-1" ? null : each.value.from_port
  to_port                      = each.value.protocol == "-1" ? null : each.value.to_port
  cidr_ipv4                    = each.value.cidr_ipv4
  referenced_security_group_id = each.value.dest_sg == null ? null : aws_security_group.this[each.value.dest_sg].id

  tags = merge(var.tags, { Name = "${var.name_prefix}-${each.key}" })
}
