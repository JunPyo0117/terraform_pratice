variable "aws_region" {
  description = "AWS region containing the public subnet and EC2 key pair."
  type        = string
  default     = "ap-northeast-2"
}

variable "public_subnet_id" {
  description = "Existing subnet with a default route to an internet gateway."
  type        = string

  validation {
    condition     = can(regex("^subnet-([0-9a-f]{8}|[0-9a-f]{17})$", var.public_subnet_id))
    error_message = "Enter an EC2 subnet ID starting with subnet-, followed by 8 or 17 hexadecimal digits."
  }
}

variable "ssh_public_key_path" {
  description = "Local path to the OpenSSH public key registered in EC2."
  type        = string
  default     = "~/.ssh/monitoring_ed25519.pub"
}

variable "allowed_cidrs" {
  description = "IPv4 CIDRs allowed to reach SSH, Prometheus, and Node Exporter."
  type        = list(string)

  validation {
    condition     = length(var.allowed_cidrs) > 0 && alltrue([for cidr in var.allowed_cidrs : can(cidrnetmask(cidr))])
    error_message = "Provide at least one valid IPv4 CIDR."
  }
}
