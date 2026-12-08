output "bastion_instance_profile_name" {
  value = aws_iam_instance_profile.bastion.name
}

output "jenkins_master_instance_profile_name" {
  value = aws_iam_instance_profile.jenkins_master.name
}

output "jenkins_agent_instance_profile_name" {
  value = aws_iam_instance_profile.jenkins_agent.name
}

output "sonarqube_instance_profile_name" {
  value = aws_iam_instance_profile.sonarqube.name
}

output "jenkins_agent_role_arn" {
  value = aws_iam_role.jenkins_agent.arn
}
output "bastion_role_arn" {
  description = "IAM Role ARN used by the Bastion Host"
  value       = aws_iam_role.bastion.arn
}