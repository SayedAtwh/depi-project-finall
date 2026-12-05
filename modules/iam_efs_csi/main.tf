data "aws_partition" "current" {}
data "aws_caller_identity" "current" {}

locals {
  use_pod_identity = var.auth_method == "pod_identity"
  use_irsa         = var.auth_method == "irsa"

  # IRSA needs the cluster OIDC provider, which only exists after the EKS cluster.
  # Until then the role is NOT created in IRSA mode (no cluster-dependent resources).
  create_role = local.use_pod_identity || (local.use_irsa && var.oidc_provider_arn != null)

  oidc_issuer_host = var.oidc_provider_url == null ? "" : replace(var.oidc_provider_url, "https://", "")
}

############################################
# Trust policy - EKS Pod Identity (no OIDC needed)
############################################
data "aws_iam_policy_document" "pod_identity_trust" {
  statement {
    sid     = "EksPodIdentity"
    effect  = "Allow"
    actions = ["sts:AssumeRole", "sts:TagSession"]

    principals {
      type        = "Service"
      identifiers = ["pods.eks.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [data.aws_caller_identity.current.account_id]
    }
  }
}

############################################
# Trust policy - IRSA (only rendered when the OIDC provider is known)
############################################
data "aws_iam_policy_document" "irsa_trust" {
  count = local.use_irsa && var.oidc_provider_arn != null ? 1 : 0

  statement {
    sid     = "EksIrsa"
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [var.oidc_provider_arn]
    }

    condition {
      test     = "StringEquals"
      variable = "${local.oidc_issuer_host}:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "${local.oidc_issuer_host}:sub"
      values   = [for sa in var.service_accounts : "system:serviceaccount:${var.namespace}:${sa}"]
    }
  }
}

resource "aws_iam_role" "this" {
  count = local.create_role ? 1 : 0

  name               = "${var.name_prefix}-efs-csi-driver-role"
  description        = "IAM role for the Amazon EFS CSI driver (${var.auth_method})"
  assume_role_policy = local.use_pod_identity ? data.aws_iam_policy_document.pod_identity_trust.json : try(data.aws_iam_policy_document.irsa_trust[0].json, null)

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-efs-csi-driver-role"
  })
}

# AWS-managed policy maintained for the EFS CSI driver. Its write actions
# (CreateAccessPoint / DeleteAccessPoint / TagResource) are scoped by
# the efs.csi.aws.com/cluster tag conditions inside the policy.
resource "aws_iam_role_policy_attachment" "efs_csi" {
  count = local.create_role ? 1 : 0

  role       = aws_iam_role.this[0].name
  policy_arn = "arn:${data.aws_partition.current.partition}:iam::aws:policy/service-role/AmazonEFSCSIDriverPolicy"
}
