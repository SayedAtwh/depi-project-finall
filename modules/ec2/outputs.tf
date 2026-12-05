output "instance_id" {
  description = "EC2 instance ID."
  value       = aws_instance.this.id
}

output "private_ip" {
  description = "Private IPv4 address."
  value       = aws_instance.this.private_ip
}

output "public_ip" {
  description = "Public IPv4 address (empty for private instances)."
  value       = aws_instance.this.public_ip
}

output "availability_zone" {
  description = "Availability Zone of the instance."
  value       = aws_instance.this.availability_zone
}

output "iam_role_arn" {
  description = "ARN of the SSM IAM role (null when enable_ssm = false)."
  value       = try(aws_iam_role.ssm[0].arn, null)
}

output "iam_role_name" {
  description = "Name of the SSM IAM role (null when enable_ssm = false)."
  value       = try(aws_iam_role.ssm[0].name, null)
}
