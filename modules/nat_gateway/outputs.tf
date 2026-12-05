output "nat_gateway_ids" {
  description = "Map of Availability Zone => NAT Gateway ID."
  value       = { for az, n in aws_nat_gateway.this : az => n.id }
}

output "nat_public_ips" {
  description = "Map of Availability Zone => NAT Gateway Elastic IP."
  value       = { for az, e in aws_eip.nat : az => e.public_ip }
}

output "eip_allocation_ids" {
  description = "Map of Availability Zone => Elastic IP allocation ID."
  value       = { for az, e in aws_eip.nat : az => e.id }
}
