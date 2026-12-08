output "alb_security_group_id" {
  value = aws_security_group.alb.id
}

output "bastion_security_group_id" {
  value = aws_security_group.bastion.id
}

output "jenkins_master_security_group_id" {
  value = aws_security_group.jenkins_master.id
}

output "jenkins_agent_security_group_id" {
  value = aws_security_group.jenkins_agent.id
}

output "sonarqube_security_group_id" {
  value = aws_security_group.sonarqube.id
}

output "eks_cluster_security_group_id" {
  value = aws_security_group.eks_cluster.id
}

output "eks_worker_security_group_id" {
  value = aws_security_group.eks_workers.id
}

output "efs_security_group_id" {
  value = aws_security_group.efs.id
}
