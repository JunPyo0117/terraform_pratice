output "public_ip" {
  value = aws_instance.monitoring.public_ip
}

output "prometheus_url" {
  description = "Prometheus URL once the service is installed and running."
  value       = "http://${aws_instance.monitoring.public_ip}:9090"
}

output "security_group_id" {
  value = aws_security_group.monitoring.id
}

output "ssh_destination" {
  value = "ubuntu@${aws_instance.monitoring.public_ip}"
}
