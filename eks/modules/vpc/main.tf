module "demo_vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "5.5.3"

  name = var.vpc_name
  cidr = var.vpc_cidr

  azs             = ["ap-northeast-2a", "ap-northeast-2c"]
  public_subnets  = [for i in range(1, 3) : cidrsubnet(var.vpc_cidr, 8, i)]
  private_subnets = [for i in range(1, 3) : cidrsubnet(var.vpc_cidr, 8, i + 100)]

  enable_dns_hostnames = true
  enable_nat_gateway   = true
  single_nat_gateway   = true

  public_subnet_tags = {
    "kubernetes.io/role/elb" = "1"
  }

  private_subnet_tags = {
    "kubernetes.io/role/internal-elb" = "1"
  }
}
