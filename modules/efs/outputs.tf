output "file_system_id" {
  description = "EFS file system ID."
  value       = aws_efs_file_system.this.id
}

output "file_system_arn" {
  description = "EFS file system ARN."
  value       = aws_efs_file_system.this.arn
}

output "dns_name" {
  description = "EFS DNS name."
  value       = aws_efs_file_system.this.dns_name
}

output "mount_targets" {
  description = "Mount target details keyed by subnet name."
  value = {
    for k, mt in aws_efs_mount_target.this : k => {
      id                   = mt.id
      subnet_id            = mt.subnet_id
      availability_zone    = mt.availability_zone_name
      ip_address           = mt.ip_address
      dns_name             = mt.mount_target_dns_name
      network_interface_id = mt.network_interface_id
    }
  }
}
