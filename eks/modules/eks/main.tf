module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "20.37.2"

  cluster_name    = var.cluster_name
  cluster_version = var.cluster_version

  cluster_endpoint_private_access = true
  cluster_endpoint_public_access  = true
  cluster_encryption_config       = {}

  authentication_mode                      = "API_AND_CONFIG_MAP"
  enable_cluster_creator_admin_permissions = true

  vpc_id     = var.vpc_id
  subnet_ids = var.subnet_ids

  cluster_addons = {
    coredns = {
      most_recent = true
    }

    kube-proxy = {
      most_recent = true
    }

    vpc-cni = {
      most_recent    = true
      before_compute = true
    }
  }

  eks_managed_node_groups = {
    demo = {
      name            = "demo-ng"
      use_name_prefix = true
      subnet_ids      = var.subnet_ids

      min_size     = 1
      max_size     = 2
      desired_size = 1

      ami_type       = "AL2023_x86_64_STANDARD"
      capacity_type  = "ON_DEMAND"
      instance_types = ["t3.medium"]

      create_iam_role            = true
      iam_role_name              = "demo-ng-role"
      iam_role_use_name_prefix   = true
      iam_role_attach_cni_policy = true

      iam_role_additional_policies = merge({
        AmazonEBSCSIDriverPolicy = "arn:aws:iam::aws:policy/service-role/AmazonEBSCSIDriverPolicy"
      }, var.node_group_additional_policies)
    }
  }
}
