terraform {
  required_version = ">= 1.3.2"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.99"
    }

    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = ">= 2.24.0, < 3.0"
    }
  }
}

provider "aws" {
  region = "ap-northeast-2"
}

provider "kubernetes" {
  host                   = module.demo_eks.cluster_endpoint
  cluster_ca_certificate = base64decode(module.demo_eks.cluster_certificate_authority_data)

  exec {
    api_version = "client.authentication.k8s.io/v1beta1"
    command     = "aws"
    args        = ["eks", "get-token", "--cluster-name", module.demo_eks.cluster_name, "--region", "ap-northeast-2"]
  }
}

module "demo_network" {
  source   = "./modules/vpc"
  vpc_name = "demo-vpc"
  vpc_cidr = "10.0.0.0/16"
}

module "demo_eks" {
  source          = "./modules/eks"
  cluster_name    = "demo-cluster"
  cluster_version = "1.35"
  vpc_id          = module.demo_network.vpc_id
  subnet_ids      = module.demo_network.private_subnets

  depends_on = [module.demo_network]
}

moved {
  from = module.demo_vpc
  to   = module.demo_network.module.demo_vpc
}

module "demo_eks_2" {
  source          = "./modules/eks"
  cluster_name    = "demo-cluster2"
  cluster_version = "1.35"
  vpc_id          = module.demo_network.vpc_id
  subnet_ids      = module.demo_network.private_subnets
}

output "demo_cluster2_name" {
  value = module.demo_eks_2.cluster_name
}

moved {
  from = module.eks
  to   = module.demo_eks.module.eks
}

module "aws_auth" {
  source  = "terraform-aws-modules/eks/aws//modules/aws-auth"
  version = "20.37.2"

  manage_aws_auth_configmap = true

  aws_auth_roles = [{
    rolearn  = module.demo_eks.eks_managed_node_groups["demo"].iam_role_arn
    username = "system:node:{{EC2PrivateDNSName}}"
    groups   = ["system:bootstrappers", "system:nodes"]
  }]

  depends_on = [module.demo_eks]
}
