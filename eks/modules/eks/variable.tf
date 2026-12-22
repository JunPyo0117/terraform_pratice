variable "cluster_name" {
  type = string
}

variable "cluster_version" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "subnet_ids" {
  type = list(string)
}

variable "node_group_additional_policies" {
  description = "Additional IAM policies to attach to the managed node group role."
  type        = map(string)
  default     = {}
}
