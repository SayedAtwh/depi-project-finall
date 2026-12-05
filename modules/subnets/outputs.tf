output "public_subnet_ids" {
  description = "Map of public subnet name => subnet ID."
  value       = { for k, s in aws_subnet.public : k => s.id }
}

output "private_subnet_ids" {
  description = "Map of private subnet name => subnet ID."
  value       = { for k, s in aws_subnet.private : k => s.id }
}

output "public_subnet_azs" {
  description = "Map of public subnet name => Availability Zone."
  value       = { for k, s in aws_subnet.public : k => s.availability_zone }
}

output "private_subnet_azs" {
  description = "Map of private subnet name => Availability Zone."
  value       = { for k, s in aws_subnet.private : k => s.availability_zone }
}

output "public_subnet_cidrs" {
  description = "Map of public subnet name => CIDR."
  value       = { for k, s in aws_subnet.public : k => s.cidr_block }
}

output "private_subnet_cidrs" {
  description = "Map of private subnet name => CIDR."
  value       = { for k, s in aws_subnet.private : k => s.cidr_block }
}
