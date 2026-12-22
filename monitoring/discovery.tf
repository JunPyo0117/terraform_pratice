resource "aws_iam_role" "prometheus_discovery" {
  name_prefix = "prometheus-ec2-discovery-"
  description = "Allows Prometheus on EC2 to discover scrape targets"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRole"
      Principal = { Service = "ec2.amazonaws.com" }
    }]
  })
}

resource "aws_iam_role_policy" "prometheus_discovery" {
  name = "describe-ec2-instances"
  role = aws_iam_role.prometheus_discovery.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = "ec2:DescribeInstances"
      Resource = "*"
      Condition = {
        StringEquals = { "aws:RequestedRegion" = var.aws_region }
      }
    }]
  })
}

resource "aws_iam_instance_profile" "prometheus_discovery" {
  name_prefix = "prometheus-ec2-discovery-"
  role        = aws_iam_role.prometheus_discovery.name
}
