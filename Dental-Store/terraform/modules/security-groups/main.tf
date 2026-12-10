resource "aws_security_group" "alb" {
  name_prefix = "${var.project_name}-${var.environment}-alb-"
  description = "Internet-facing application load balancer"
  vpc_id      = var.vpc_id

  ingress {
    description = "HTTP"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "HTTPS"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-${var.environment}-alb-sg"
  }
}

resource "aws_security_group" "bastion" {
  name_prefix = "${var.project_name}-${var.environment}-bastion-"
  description = "Restricted SSH administration access"
  vpc_id      = var.vpc_id

  ingress {
    description = "SSH from administrator"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.administrator_cidr]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-${var.environment}-bastion-sg"
  }
}

resource "aws_security_group" "jenkins_master" {
  name_prefix = "${var.project_name}-${var.environment}-jenkins-master-"
  description = "Jenkins controller"
  vpc_id      = var.vpc_id

  ingress {
    description     = "Jenkins UI from bastion"
    from_port       = 8080
    to_port         = 8080
    protocol        = "tcp"
    security_groups = [aws_security_group.bastion.id]
  }

  ingress {
    description     = "SSH from bastion"
    from_port       = 22
    to_port         = 22
    protocol        = "tcp"
    security_groups = [aws_security_group.bastion.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-${var.environment}-jenkins-master-sg"
  }
}

resource "aws_security_group" "jenkins_agent" {
  name_prefix = "${var.project_name}-${var.environment}-jenkins-agent-"
  description = "Jenkins pipeline agent"
  vpc_id      = var.vpc_id

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-${var.environment}-jenkins-agent-sg"
  }
}

resource "aws_security_group" "sonarqube" {
  name_prefix = "${var.project_name}-${var.environment}-sonarqube-trivy-"
  description = "Private SonarQube and Trivy host"
  vpc_id      = var.vpc_id

  ingress {
    description     = "SonarQube UI from Jenkins master"
    from_port       = 9000
    to_port         = 9000
    protocol        = "tcp"
    security_groups = [aws_security_group.jenkins_master.id]
  }

  ingress {
    description     = "SSH from Jenkins agent for remote Trivy scans"
    from_port       = 22
    to_port         = 22
    protocol        = "tcp"
    security_groups = [aws_security_group.jenkins_agent.id]
  }

  ingress {
    description     = "SonarQube UI from Jenkins agent"
    from_port       = 9000
    to_port         = 9000
    protocol        = "tcp"
    security_groups = [aws_security_group.jenkins_agent.id]
  }

  ingress {
    description     = "SonarQube UI from bastion"
    from_port       = 9000
    to_port         = 9000
    protocol        = "tcp"
    security_groups = [aws_security_group.bastion.id]
  }

  ingress {
    description     = "SSH administration from bastion"
    from_port       = 22
    to_port         = 22
    protocol        = "tcp"
    security_groups = [aws_security_group.bastion.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-${var.environment}-sonarqube-trivy-sg"
  }
}

resource "aws_security_group" "eks_cluster" {
  name_prefix = "${var.project_name}-${var.environment}-eks-cluster-"
  description = "EKS control plane communication"
  vpc_id      = var.vpc_id

  ingress {
    description     = "Kubernetes API from bastion"
    from_port       = 443
    to_port         = 443
    protocol        = "tcp"
    security_groups = [aws_security_group.bastion.id]
  }

  ingress {
    description     = "Kubernetes API from Jenkins agent"
    from_port       = 443
    to_port         = 443
    protocol        = "tcp"
    security_groups = [aws_security_group.jenkins_agent.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-${var.environment}-eks-cluster-sg"
  }
}

resource "aws_security_group" "eks_workers" {
  name_prefix = "${var.project_name}-${var.environment}-eks-workers-"
  description = "EKS worker nodes"
  vpc_id      = var.vpc_id

  ingress {
    description = "Worker node-to-node traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    self        = true
  }

  ingress {
    description     = "Kubelet API from EKS control plane"
    from_port       = 10250
    to_port         = 10250
    protocol        = "tcp"
    security_groups = [aws_security_group.eks_cluster.id]
  }

  ingress {
    description     = "Application traffic from ALB"
    from_port       = 30000
    to_port         = 32767
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
  }

  ingress {
    description     = "Application traffic from EKS cluster"
    from_port       = 30000
    to_port         = 32767
    protocol        = "tcp"
    security_groups = [aws_security_group.eks_cluster.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-${var.environment}-eks-worker-sg"
  }
}

resource "aws_security_group" "efs" {
  name_prefix = "${var.project_name}-${var.environment}-efs-"
  description = "NFS access for EKS worker nodes"
  vpc_id      = var.vpc_id

  ingress {
    description     = "NFS from EKS workers"
    from_port       = 2049
    to_port         = 2049
    protocol        = "tcp"
    security_groups = [aws_security_group.eks_workers.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-${var.environment}-efs-sg"
  }
}

resource "aws_vpc_security_group_ingress_rule" "jenkins_agent_ssh_from_master" {
  security_group_id            = aws_security_group.jenkins_agent.id
  description                  = "SSH from Jenkins master"
  referenced_security_group_id = aws_security_group.jenkins_master.id
  from_port                    = 22
  to_port                      = 22
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "jenkins_agent_ssh_from_bastion" {
  security_group_id            = aws_security_group.jenkins_agent.id
  description                  = "SSH administration from bastion"
  referenced_security_group_id = aws_security_group.bastion.id
  from_port                    = 22
  to_port                      = 22
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "jenkins_agent_jnlp_from_master" {
  security_group_id            = aws_security_group.jenkins_agent.id
  description                  = "Jenkins agent communication from master"
  referenced_security_group_id = aws_security_group.jenkins_master.id
  from_port                    = 50000
  to_port                      = 50000
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "jenkins_master_jnlp_from_agent" {
  security_group_id            = aws_security_group.jenkins_master.id
  description                  = "Jenkins JNLP communication from agent"
  referenced_security_group_id = aws_security_group.jenkins_agent.id
  from_port                    = 50000
  to_port                      = 50000
  ip_protocol                  = "tcp"

}
resource "aws_vpc_security_group_ingress_rule" "eks_api_from_workers" {
  security_group_id            = aws_security_group.eks_cluster.id
  description                  = "Kubernetes API from EKS worker nodes"
  referenced_security_group_id = aws_security_group.eks_workers.id
  from_port                    = 443
  to_port                      = 443
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "eks_api_from_jenkins_agent" {
  security_group_id            = aws_security_group.eks_cluster.id
  description                  = "Kubernetes API from Jenkins agent"
  referenced_security_group_id = aws_security_group.jenkins_agent.id
  from_port                    = 443
  to_port                      = 443
  ip_protocol                  = "tcp"
}


