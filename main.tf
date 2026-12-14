terraform {
  required_version = ">= 1.1"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "5.26.0"
    }
  }
}

provider "aws" {}

module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "5.5.3"

  name = "demo-vpc"
  cidr = "10.0.0.0/16"

  azs             = ["ap-northeast-2a", "ap-northeast-2b"]
  public_subnets  = ["10.0.1.0/24", "10.0.2.0/24"]
  private_subnets = ["10.0.101.0/24", "10.0.102.0/24"]

  enable_nat_gateway = true
  single_nat_gateway = true

  manage_default_network_acl    = false
  manage_default_route_table    = false
  manage_default_security_group = false
}

moved {
  from = aws_vpc.demo_vpc
  to   = module.vpc.aws_vpc.this[0]
}

output "vpc_id" {
  value = module.vpc.vpc_id
}

resource "aws_security_group" "demo_sg" {
  name = "demo-sg"
  vpc_id = module.vpc.vpc_id
  description = "Demo security group"

  ingress {
    from_port = 22
    to_port = 22
    protocol = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port = 0
    to_port = 0
    protocol = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

locals {
  demo_repository = [
    "demo-0",
    "demo-a",
    "demo-b",
    "demo-c",
    "demo-d",
  ]
}

resource "aws_ecr_repository" "demo_repository" {
  for_each = toset(local.demo_repository)
  name = each.key
  image_tag_mutability = "IMMUTABLE"

  encryption_configuration {
    encryption_type = "KMS"
  }

  image_scanning_configuration {
    scan_on_push = true
  }
}

data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }
}

resource "aws_security_group" "demo_alb_sg" {
  name        = "demo-alb-sg"
  description = "Public HTTP to the application load balancer"
  vpc_id      = module.vpc.vpc_id

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_security_group" "demo_ec2_sg" {
  name        = "demo-ec2-sg"
  description = "HTTP from the application load balancer"
  vpc_id      = module.vpc.vpc_id

  ingress {
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = [aws_security_group.demo_alb_sg.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_instance" "demo_ec2" {
  for_each                    = toset(["1", "2"])
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = "t2.micro"
  subnet_id                   = module.vpc.private_subnets[tonumber(each.key) % 2]
  associate_public_ip_address = false
  vpc_security_group_ids      = [aws_security_group.demo_ec2_sg.id]

  user_data_replace_on_change = true
  user_data = <<-USER_DATA
    #!/bin/bash
    set -euo pipefail
    apt-get update
    apt-get install -y nginx
    systemctl enable --now nginx
  USER_DATA

  depends_on = [module.vpc]
}

moved {
  from = aws_instance.demo_ec2
  to   = aws_instance.demo_ec2["2"]
}

resource "aws_lb" "demo_alb" {
  name               = "demo-alb"
  load_balancer_type = "application"
  internal           = false
  security_groups    = [aws_security_group.demo_alb_sg.id]
  subnets            = module.vpc.public_subnets

  depends_on = [module.vpc]
}

resource "aws_lb_target_group" "demo_tg_80" {
  name        = "demo-tg-80"
  port        = 80
  protocol    = "HTTP"
  target_type = "instance"
  vpc_id      = module.vpc.vpc_id

  health_check {
    path = "/"
  }
}

resource "aws_lb_target_group_attachment" "demo_alb_tg_attachment" {
  for_each         = aws_instance.demo_ec2
  target_group_arn = aws_lb_target_group.demo_tg_80.arn
  target_id        = each.value.id
  port             = 80
}

moved {
  from = aws_lb_target_group_attachment.demo_alb_tg_attachment
  to   = aws_lb_target_group_attachment.demo_alb_tg_attachment["2"]
}

resource "aws_lb_listener" "demo_listener" {
  load_balancer_arn = aws_lb.demo_alb.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type = "fixed-response"

    fixed_response {
      content_type = "text/plain"
      status_code  = "403"
    }
  }
}

resource "aws_lb_listener_rule" "demo_listener_rule_http" {
  listener_arn = aws_lb_listener.demo_listener.arn
  priority     = 1

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.demo_tg_80.arn
  }

  condition {
    path_pattern {
      values = ["/"]
    }
  }
}

output "alb_url" {
  value = "http://${aws_lb.demo_alb.dns_name}"
}

resource "aws_s3_bucket" "demo_bucket" {
  bucket_prefix = "demo-bucket"
  force_destroy = true
}

resource "aws_s3_bucket_public_access_block" "block_public_access" {
  bucket = aws_s3_bucket.demo_bucket.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_object" "demo_index" {
  bucket       = aws_s3_bucket.demo_bucket.id
  key          = "index.html"
  source       = "${path.module}/index.html"
  source_hash  = filemd5("${path.module}/index.html")
  content_type = "text/html; charset=utf-8"
}

resource "aws_cloudfront_origin_access_control" "demo_oac" {
  name                              = "demo-oac"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

data "aws_cloudfront_cache_policy" "demo_cache_policy" {
  name = "Managed-CachingOptimized"
}

resource "aws_cloudfront_distribution" "demo_cf" {
  enabled             = true
  default_root_object = aws_s3_object.demo_index.key

  origin {
    origin_id                = aws_s3_bucket.demo_bucket.id
    domain_name              = aws_s3_bucket.demo_bucket.bucket_regional_domain_name
    origin_access_control_id = aws_cloudfront_origin_access_control.demo_oac.id
  }

  default_cache_behavior {
    allowed_methods        = ["GET", "HEAD"]
    cached_methods         = ["GET", "HEAD"]
    cache_policy_id        = data.aws_cloudfront_cache_policy.demo_cache_policy.id
    target_origin_id       = aws_s3_bucket.demo_bucket.id
    viewer_protocol_policy = "redirect-to-https"
    compress               = true
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  viewer_certificate {
    cloudfront_default_certificate = true
  }
}

resource "aws_s3_bucket_policy" "demo_cloudfront_read" {
  bucket = aws_s3_bucket.demo_bucket.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid       = "AllowCloudFrontRead"
      Effect    = "Allow"
      Principal = { Service = "cloudfront.amazonaws.com" }
      Action    = "s3:GetObject"
      Resource  = "${aws_s3_bucket.demo_bucket.arn}/*"
      Condition = {
        StringEquals = {
          "AWS:SourceArn" = aws_cloudfront_distribution.demo_cf.arn
        }
      }
    }]
  })

  depends_on = [aws_s3_bucket_public_access_block.block_public_access]
}

output "cloudfront_url" {
  value = "https://${aws_cloudfront_distribution.demo_cf.domain_name}"
}
