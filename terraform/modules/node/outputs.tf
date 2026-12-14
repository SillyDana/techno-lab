output "hostname" {
  description = "Hostname of the node"
  value       = var.hostname
}

output "private_ip" {
  description = "Private IPv4 address"
  value       = aws_instance.this.private_ip
}

output "public_ip" {
  description = "Public IPv4 address, empty for nodes without one"
  value       = aws_instance.this.public_ip
}

output "id" {
  description = "EC2 instance ID"
  value       = aws_instance.this.id
}
