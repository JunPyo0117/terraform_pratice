resource "aws_security_group" "exporter" {
  name_prefix = "node-exporter-"
  description = "Allow Prometheus to scrape Node Exporter"
  vpc_id      = data.aws_subnet.public.vpc_id

  ingress {
    description     = "Node Exporter scrape from Prometheus"
    protocol        = "tcp"
    from_port       = 9100
    to_port         = 9100
    security_groups = [aws_security_group.monitoring.id]
  }

  ingress {
    description = "SSH administration"
    protocol    = "tcp"
    from_port   = 22
    to_port     = 22
    cidr_blocks = var.allowed_cidrs
  }

  ingress {
    description = "Node Exporter metrics for approved client IPs"
    protocol    = "tcp"
    from_port   = 9100
    to_port     = 9100
    cidr_blocks = var.allowed_cidrs
  }

  egress {
    protocol    = "-1"
    from_port   = 0
    to_port     = 0
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "node-exporter"
  }
}

resource "aws_instance" "exporter" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = "t2.micro"
  subnet_id                   = data.aws_subnet.public.id
  associate_public_ip_address = true
  vpc_security_group_ids      = [aws_security_group.exporter.id]

  user_data = <<-CLOUD_CONFIG
    #cloud-config
    ssh_authorized_keys:
      - ${trimspace(file(pathexpand(var.ssh_public_key_path)))}
    package_update: true
    packages:
      - docker.io
    runcmd:
      - [systemctl, enable, --now, docker]
      - >-
        docker run -d --name node-exporter --restart unless-stopped
        --net=host --pid=host -v /:/host:ro,rslave
        quay.io/prometheus/node-exporter:latest --path.rootfs=/host
  CLOUD_CONFIG

  metadata_options {
    http_tokens = "required"
  }

  root_block_device {
    volume_type = "gp3"
    volume_size = 8
    encrypted   = true
  }

  tags = {
    Name       = "node-exporter"
    Monitoring = "node-exporter"
  }
}

output "node_exporter_target" {
  description = "Private Node Exporter endpoint for the Prometheus targets list."
  value       = "${aws_instance.exporter.private_ip}:9100"
}

output "node_exporter_ssh_destination" {
  description = "SSH login for the Node Exporter instance."
  value       = "ubuntu@${aws_instance.exporter.public_ip}"
}
