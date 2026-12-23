resource "aws_efs_file_system" "nfs" {
  encrypted = true

  tags = {
    Name = local.name
  }
}

resource "aws_security_group" "nfs" {
  name_prefix = "${local.name}-nfs-"
  description = "Allow NFS from EKS worker nodes"
  vpc_id      = module.vpc.vpc_id
}

resource "aws_vpc_security_group_ingress_rule" "nfs" {
  security_group_id            = aws_security_group.nfs.id
  referenced_security_group_id = module.eks.node_security_group_id
  ip_protocol                  = "tcp"
  from_port                    = 2049
  to_port                      = 2049
}

resource "aws_efs_mount_target" "nfs" {
  count = length(module.vpc.azs)

  file_system_id  = aws_efs_file_system.nfs.id
  subnet_id       = module.vpc.public_subnets[count.index]
  security_groups = [aws_security_group.nfs.id]
}

output "nfs_storage_class" {
  value = templatefile("${path.module}/k8s/storageclass.yaml.tftpl", {
    nfs_server = aws_efs_file_system.nfs.dns_name
  })
}
