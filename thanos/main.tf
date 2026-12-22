terraform {
  required_version = ">= 1.3.2"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.99"
    }
  }
}

provider "aws" {
  region = "ap-northeast-2"
}

module "network" {
  source   = "../eks/modules/vpc"
  vpc_name = "demo-thanos-vpc"
  vpc_cidr = "10.1.0.0/16"
}

module "eks" {
  source          = "../eks/modules/eks"
  cluster_name    = "demo-thanos"
  cluster_version = "1.35"
  vpc_id          = module.network.vpc_id
  subnet_ids      = module.network.private_subnets

  node_group_additional_policies = {
    AmazonS3FullAccess = "arn:aws:iam::aws:policy/AmazonS3FullAccess"
  }
}

resource "aws_s3_bucket" "thanos" {
  bucket = var.bucket_name
}

resource "aws_s3_bucket_public_access_block" "thanos" {
  bucket = aws_s3_bucket.thanos.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

variable "bucket_name" {
  description = "Globally unique name for the Thanos object storage bucket."
  type        = string
  default     = "demo-thanos-73948216"
}

output "cluster_name" {
  value = module.eks.cluster_name
}

output "bucket_name" {
  value = aws_s3_bucket.thanos.bucket
}
