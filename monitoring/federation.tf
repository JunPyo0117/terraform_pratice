resource "aws_instance" "federation" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = "t2.micro"
  subnet_id                   = data.aws_subnet.public.id
  associate_public_ip_address = true
  key_name                    = aws_key_pair.monitoring.key_name
  vpc_security_group_ids      = [aws_security_group.monitoring.id]

  user_data = <<-CLOUD_CONFIG
    #cloud-config
    package_update: true
    packages:
      - docker.io
    runcmd:
      - [systemctl, enable, --now, docker]
      - [usermod, -aG, docker, ubuntu]
  CLOUD_CONFIG

  metadata_options {
    http_tokens = "required"
  }

  root_block_device {
    volume_type = "gp3"
    volume_size = 20
    encrypted   = true
  }

  tags = {
    Name = "demo-prometheus-federation"
  }
}

output "federation_ssh_destination" {
  description = "SSH login for the Prometheus federation instance."
  value       = "ubuntu@${aws_instance.federation.public_ip}"
}
