output "vpc_id" {
  description = "ID of the homelab VPC"
  value       = aws_vpc.homelab.id
}

output "vpc_cidr" {
  description = "VPC CIDR block"
  value       = aws_vpc.homelab.cidr_block
}

output "public_subnet_ids" {
  description = "Public subnet IDs"
  value       = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  description = "Private subnet IDs"
  value       = aws_subnet.private[*].id
}

output "internal_security_group_id" {
  description = "Internal security group ID"
  value       = aws_security_group.internal.id
}
