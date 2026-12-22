resource "aws_security_group" "pushgateway" {
  name_prefix = "pushgateway-"
  description = "Allow approved clients to reach Pushgateway"
  vpc_id      = data.aws_subnet.public.vpc_id

  ingress {
    description = "Pushgateway UI and metric pushes"
    protocol    = "tcp"
    from_port   = 9091
    to_port     = 9091
    cidr_blocks = var.allowed_cidrs
  }

  ingress {
    description     = "Metric pushes from the lab exporter instance"
    protocol        = "tcp"
    from_port       = 9091
    to_port         = 9091
    security_groups = [aws_security_group.exporter.id]
  }

  tags = {
    Name = "pushgateway"
  }
}

output "pushgateway_url" {
  description = "Pushgateway web UI on the primary Prometheus instance."
  value       = "http://${aws_instance.monitoring.public_ip}:9091"
}
