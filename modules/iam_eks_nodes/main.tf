data "aws_partition" "current" {}

locals {
  base_policies = {
    worker_node  = "arn:${data.aws_partition.current.partition}:iam::aws:policy/AmazonEKSWorkerNodePolicy"
    ecr_readonly = "arn:${data.aws_partition.current.partition}:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
  }

  # AWS recommends moving the CNI permissions to the aws-node service account
  # (IRSA / Pod Identity). Keep it on the node role by default for a simple,
  # working first cluster; set attach_cni_policy = false once the VPC CNI add-on
  # has its own role.
  cni_policy = var.attach_cni_policy ? {
    cni = "arn:${data.aws_partition.current.partition}:iam::aws:policy/AmazonEKS_CNI_Policy"
  } : {}

  policies = merge(local.base_policies, local.cni_policy, var.additional_policy_arns)
}

data "aws_iam_policy_document" "assume_role" {
  statement {
    sid     = "EC2AssumeRole"
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "this" {
  name                 = "${var.name_prefix}-eks-node-role"
  description          = "IAM role for EKS managed node group worker nodes"
  assume_role_policy   = data.aws_iam_policy_document.assume_role.json
  max_session_duration = 3600

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-eks-node-role"
  })
}

resource "aws_iam_role_policy_attachment" "this" {
  for_each = local.policies

  role       = aws_iam_role.this.name
  policy_arn = each.value
}
