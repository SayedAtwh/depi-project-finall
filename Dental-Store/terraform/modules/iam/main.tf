data "aws_partition" "current" {}

resource "aws_iam_role" "bastion" {
  name = "${var.project_name}-${var.environment}-bastion-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "ec2.amazonaws.com"
      }
      Action = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "bastion_ssm" {
  role       = aws_iam_role.bastion.name
  policy_arn = "arn:${data.aws_partition.current.partition}:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "bastion" {
  name = "${var.project_name}-${var.environment}-bastion-profile"
  role = aws_iam_role.bastion.name
}

resource "aws_iam_role" "jenkins_master" {
  name = "${var.project_name}-${var.environment}-jenkins-master-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "ec2.amazonaws.com"
      }
      Action = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "jenkins_master_ssm" {
  role       = aws_iam_role.jenkins_master.name
  policy_arn = "arn:${data.aws_partition.current.partition}:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "jenkins_master" {
  name = "${var.project_name}-${var.environment}-jenkins-master-profile"
  role = aws_iam_role.jenkins_master.name
}

resource "aws_iam_role" "jenkins_agent" {
  name = "${var.project_name}-${var.environment}-jenkins-agent-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "ec2.amazonaws.com"
      }
      Action = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "jenkins_agent_ssm" {
  role       = aws_iam_role.jenkins_agent.name
  policy_arn = "arn:${data.aws_partition.current.partition}:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_policy" "jenkins_ecr" {
  name        = "${var.project_name}-${var.environment}-jenkins-ecr-policy"
  description = "Allows the Jenkins agent to authenticate and push to project ECR repositories"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ecr:GetAuthorizationToken"
        ]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "ecr:BatchCheckLayerAvailability",
          "ecr:BatchGetImage",
          "ecr:CompleteLayerUpload",
          "ecr:GetDownloadUrlForLayer",
          "ecr:InitiateLayerUpload",
          "ecr:PutImage",
          "ecr:UploadLayerPart"
        ]
        Resource = [
          "arn:${data.aws_partition.current.partition}:ecr:${var.aws_region}:${var.account_id}:repository/dental-store-frontend",
          "arn:${data.aws_partition.current.partition}:ecr:${var.aws_region}:${var.account_id}:repository/dental-store-backend"
        ]
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "jenkins_agent_ecr" {
  role       = aws_iam_role.jenkins_agent.name
  policy_arn = aws_iam_policy.jenkins_ecr.arn
}

resource "aws_iam_instance_profile" "jenkins_agent" {
  name = "${var.project_name}-${var.environment}-jenkins-agent-profile"
  role = aws_iam_role.jenkins_agent.name
}

resource "aws_iam_role" "sonarqube" {
  name = "${var.project_name}-${var.environment}-sonarqube-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "ec2.amazonaws.com"
      }
      Action = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "sonarqube_ssm" {
  role       = aws_iam_role.sonarqube.name
  policy_arn = "arn:${data.aws_partition.current.partition}:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "sonarqube" {
  name = "${var.project_name}-${var.environment}-sonarqube-profile"
  role = aws_iam_role.sonarqube.name
}
resource "aws_iam_role_policy" "bastion_eks_access" {
  name = "${var.project_name}-${var.environment}-bastion-eks-access"
  role = aws_iam_role.bastion.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "eks:DescribeCluster"
        ]
        Resource = "arn:${data.aws_partition.current.partition}:eks:${var.aws_region}:${var.account_id}:cluster/${var.project_name}-${var.environment}"
      }
    ]
  })
}


resource "aws_iam_role_policy" "bastion_ssm_ssh_bootstrap" {
  name = "${var.project_name}-${var.environment}-bastion-ssm-bootstrap"
  role = aws_iam_role.bastion.id

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Sid    = "DescribeSSMInstances"
        Effect = "Allow"

        Action = [
          "ssm:DescribeInstanceInformation"
        ]

        Resource = "*"
      },
      {
        Sid    = "SendSSHBootstrapCommand"
        Effect = "Allow"

        Action = [
          "ssm:SendCommand"
        ]

        Resource = [
          "arn:${data.aws_partition.current.partition}:ssm:${var.aws_region}::document/AWS-RunShellScript",
          "arn:${data.aws_partition.current.partition}:ec2:${var.aws_region}:${var.account_id}:instance/*"
        ]
      },
      {
        Sid    = "ReadSSMCommandResults"
        Effect = "Allow"

        Action = [
          "ssm:GetCommandInvocation"
        ]

        Resource = "*"
      },
      {
        Sid    = "DescribeEC2SecurityGroups"
        Effect = "Allow"

        Action = [
          "ec2:DescribeSecurityGroups"
        ]

        Resource = "*"
      }
    ]
  })
}

resource "aws_iam_role_policy" "bastion_eks_addon_preflight" {
  name = "${var.project_name}-${var.environment}-bastion-eks-addon-preflight"
  role = aws_iam_role.bastion.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "InspectEfsCsiRolePolicies"
        Effect   = "Allow"
        Action   = ["iam:ListAttachedRolePolicies"]
        Resource = "arn:${data.aws_partition.current.partition}:iam::${var.account_id}:role/${var.project_name}-${var.environment}-efs-csi-controller"
      },
      {
        Sid      = "DescribeProjectEfsMountTargets"
        Effect   = "Allow"
        Action   = ["elasticfilesystem:DescribeMountTargets"]
        Resource = "arn:${data.aws_partition.current.partition}:elasticfilesystem:${var.aws_region}:${var.account_id}:file-system/${var.efs_file_system_id}"
      }
    ]
  })
}