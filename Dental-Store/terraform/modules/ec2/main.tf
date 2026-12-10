data "aws_ssm_parameter" "amazon_linux_2023" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

locals {
  amazon_linux_2023_ami = coalesce(var.ami_id, data.aws_ssm_parameter.amazon_linux_2023.value)
}

resource "aws_instance" "bastion" {
  ami                         = local.amazon_linux_2023_ami
  instance_type               = var.bastion_instance_type
  subnet_id                   = var.public_subnet_ids[0]
  vpc_security_group_ids      = [var.bastion_security_group_id]
  iam_instance_profile        = var.bastion_instance_profile_name
  associate_public_ip_address = true
  key_name                    = var.bastion_key_name

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  tags = {
    Name = "${var.project_name}-${var.environment}-bastion"
  }
}

resource "aws_instance" "jenkins_master" {
  ami                         = local.amazon_linux_2023_ami
  instance_type               = var.jenkins_master_instance_type
  subnet_id                   = var.private_subnet_ids[0]
  vpc_security_group_ids      = [var.jenkins_master_security_group_id]
  iam_instance_profile        = var.jenkins_master_instance_profile_name
  associate_public_ip_address = false

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  tags = {
    Name = "${var.project_name}-${var.environment}-jenkins-master"
  }
}

resource "aws_instance" "jenkins_agent" {
  ami                         = local.amazon_linux_2023_ami
  instance_type               = var.jenkins_agent_instance_type
  subnet_id                   = var.private_subnet_ids[0]
  vpc_security_group_ids      = [var.jenkins_agent_security_group_id]
  iam_instance_profile        = var.jenkins_agent_instance_profile_name
  associate_public_ip_address = false

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  tags = {
    Name = "${var.project_name}-${var.environment}-jenkins-agent"
  }
}

resource "aws_instance" "sonarqube" {
  ami                         = local.amazon_linux_2023_ami
  instance_type               = var.sonarqube_instance_type
  subnet_id                   = var.private_subnet_ids[1]
  vpc_security_group_ids      = [var.sonarqube_security_group_id]
  iam_instance_profile        = var.sonarqube_instance_profile_name
  associate_public_ip_address = false

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  tags = {
    Name = "${var.project_name}-${var.environment}-sonarqube-trivy"
  }
}
