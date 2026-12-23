terraform {
  required_version = ">= 1.3.2"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.99"
    }
  }
}

locals {
  name   = "grafana-oss-lab"
  region = "ap-northeast-2"
}

provider "aws" {
  region = local.region
}

module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "5.5.3"

  name = local.name
  cidr = "10.42.0.0/16"
  azs  = ["ap-northeast-2a", "ap-northeast-2c"]

  public_subnets          = ["10.42.1.0/24", "10.42.2.0/24"]
  map_public_ip_on_launch = true
  enable_dns_hostnames    = true

  public_subnet_tags = {
    "kubernetes.io/role/elb" = "1"
  }
}
