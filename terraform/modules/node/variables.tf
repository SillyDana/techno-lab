variable "hostname" {
  type        = string
  description = "Hostname and Name tag of the node, for example bastion-01"
}

variable "role" {
  type        = string
  description = "Role of the node: bastion, app, db or logs"
}

variable "ami_id" {
  type        = string
  description = "AMI to boot from"
}

variable "instance_type" {
  type        = string
  description = "EC2 instance type"
}

variable "subnet_id" {
  type        = string
  description = "Subnet the node lives in"
}

variable "private_ip" {
  type        = string
  description = "Fixed private IPv4 address"
}

variable "security_group_ids" {
  type        = list(string)
  description = "Security groups attached to the node"
}

variable "key_name" {
  type        = string
  description = "Name of the EC2 key pair for the first login"
}

variable "public" {
  type        = bool
  description = "Whether the node gets a public IPv4 address"
  default     = false
}

variable "user_data" {
  type        = string
  description = "cloud-init user data (rendered by the caller)"
  default     = null
}

variable "root_volume_gb" {
  type        = number
  description = "Size of the root volume in GB"
  default     = 10
}
