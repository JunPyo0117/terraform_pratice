terraform {
  required_version = ">= 1.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "5.26.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

data "aws_subnet" "public" {
  id = var.public_subnet_id
}

data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }

  filter {
    name   = "state"
    values = ["available"]
  }
}

resource "aws_security_group" "monitoring" {
  name_prefix = "monitoring-"
  description = "SSH and Prometheus monitoring access"
  vpc_id      = data.aws_subnet.public.vpc_id

  dynamic "ingress" {
    for_each = {
      Grafana       = 3000
      SSH           = 22
      Prometheus    = 9090
      Node_Exporter = 9100
    }

    content {
      description = ingress.key
      protocol    = "tcp"
      from_port   = ingress.value
      to_port     = ingress.value
      cidr_blocks = var.allowed_cidrs
    }
  }

  ingress {
    description = "Prometheus federation between monitoring instances"
    protocol    = "tcp"
    from_port   = 9090
    to_port     = 9090
    self        = true
  }

  egress {
    protocol    = "-1"
    from_port   = 0
    to_port     = 0
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "monitoring"
  }
}

resource "aws_key_pair" "monitoring" {
  key_name_prefix = "monitoring-"
  public_key      = trimspace(file(pathexpand(var.ssh_public_key_path)))
}

resource "aws_instance" "monitoring" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = "t2.micro"
  subnet_id                   = data.aws_subnet.public.id
  associate_public_ip_address = true
  key_name                    = aws_key_pair.monitoring.key_name
  vpc_security_group_ids      = [aws_security_group.monitoring.id, aws_security_group.pushgateway.id]
  iam_instance_profile        = aws_iam_instance_profile.prometheus_discovery.name

  metadata_options {
    http_tokens = "required"
  }

  root_block_device {
    volume_type = "gp3"
    volume_size = 20
    encrypted   = true
  }

  tags = {
    Name = "monitoring"
  }
}
