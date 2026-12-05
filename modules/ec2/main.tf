data "aws_partition" "current" {}

############################################
# Optional per-instance IAM role for SSM Session Manager
# (lets you reach private instances without SSH / bastion)
############################################
data "aws_iam_policy_document" "ec2_assume" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "ssm" {
  count = var.enable_ssm ? 1 : 0

  name               = "${var.name_prefix}-${var.instance_name}-ec2-role"
  description        = "EC2 role for ${var.instance_name} (SSM Session Manager)"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume.json

  tags = merge(var.tags, { Name = "${var.name_prefix}-${var.instance_name}-ec2-role" })
}

resource "aws_iam_role_policy_attachment" "ssm" {
  count = var.enable_ssm ? 1 : 0

  role       = aws_iam_role.ssm[0].name
  policy_arn = "arn:${data.aws_partition.current.partition}:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "ssm" {
  count = var.enable_ssm ? 1 : 0

  name = "${var.name_prefix}-${var.instance_name}-profile"
  role = aws_iam_role.ssm[0].name

  tags = merge(var.tags, { Name = "${var.name_prefix}-${var.instance_name}-profile" })
}

############################################
# EC2 instance
############################################
resource "aws_instance" "this" {
  ami                         = var.ami_id
  instance_type               = var.instance_type
  subnet_id                   = var.subnet_id
  vpc_security_group_ids      = var.security_group_ids
  key_name                    = var.key_name
  associate_public_ip_address = var.associate_public_ip_address
  iam_instance_profile        = var.enable_ssm ? aws_iam_instance_profile.ssm[0].name : var.iam_instance_profile
  user_data                   = var.user_data
  user_data_replace_on_change = false
  monitoring                  = var.detailed_monitoring
  disable_api_termination     = var.termination_protection
  ebs_optimized               = true

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required" # IMDSv2 only
    http_put_response_hop_limit = var.imds_hop_limit
    instance_metadata_tags      = "disabled"
  }

  root_block_device {
    volume_type           = "gp3"
    volume_size           = var.root_volume_size
    iops                  = var.root_volume_iops
    throughput            = var.root_volume_throughput
    encrypted             = true
    kms_key_id            = var.kms_key_id
    delete_on_termination = true

    tags = merge(var.tags, { Name = "${var.name_prefix}-${var.instance_name}-root" })
  }

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-${var.instance_name}"
    Role = var.instance_name
  })

  lifecycle {
    # A newer AMI in the SSM parameter must not silently replace a running server.
    ignore_changes = [ami]
  }
}
