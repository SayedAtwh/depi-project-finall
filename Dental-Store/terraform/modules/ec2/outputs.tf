output "bastion_instance_id" {
  value = aws_instance.bastion.id
}

output "bastion_public_ip" {
  value = aws_instance.bastion.public_ip
}

output "jenkins_master_instance_id" {
  value = aws_instance.jenkins_master.id
}

output "jenkins_master_private_ip" {
  value = aws_instance.jenkins_master.private_ip
}

output "jenkins_agent_instance_id" {
  value = aws_instance.jenkins_agent.id
}

output "jenkins_agent_private_ip" {
  value = aws_instance.jenkins_agent.private_ip
}

output "sonarqube_instance_id" {
  value = aws_instance.sonarqube.id
}

output "sonarqube_private_ip" {
  value = aws_instance.sonarqube.private_ip
}
