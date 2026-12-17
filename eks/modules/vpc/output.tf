output "vpc_id" {
  value = module.demo_vpc.vpc_id
}

output "private_subnets" {
  value = module.demo_vpc.private_subnets
}
