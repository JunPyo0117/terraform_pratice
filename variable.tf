variable "security_group_name" {
  type        = string
  description = "Name of the EC2 security group."
  default     = "demo-sg"
}

variable "ingress_port" {
  type        = number
  description = "TCP port allowed by the EC2 security group."
  default     = 22
}

variable "key_pair_name" {
  type        = string
  description = "Name of the EC2 SSH key pair."
  default     = "demo-key-pair"
}

variable "instance_type" {
  type        = string
  description = "EC2 instance type for the demo instance."
  default     = "t3.micro"
}

variable "root_block_device_volume_type" {
  type        = string
  description = "EBS volume type for the EC2 root disk."
  default     = "gp2"
}

variable "root_block_device_volume_size" {
  type        = number
  description = "Size of the EC2 root disk in GiB."
  default     = 10
}
