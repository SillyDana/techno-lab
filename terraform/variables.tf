variable "aws_region" {
  type        = string
  description = "AWS region for all resources"
  default     = "eu-north-1"
}

variable "name_prefix" {
  type        = string
  description = "Prefix for resource names"
  default     = "techno"
}

variable "vpc_cidr" {
  type        = string
  description = "Private IPv4 network that contains all four nodes"
  default     = "10.30.0.0/16"

  validation {
    condition     = can(cidrhost(var.vpc_cidr, 0))
    error_message = "vpc_cidr must be a valid IPv4 CIDR block, for example 10.30.0.0/16."
  }
}

variable "public_subnet_cidr" {
  type        = string
  description = "Subnet for the nodes that have a public IP (bastion, app)"
  default     = "10.30.0.0/24"
}

variable "private_subnet_cidr" {
  type        = string
  description = "Subnet for the nodes with no route to the internet (db, logs)"
  default     = "10.30.1.0/24"
}

variable "mgmt_cidr" {
  type        = string
  description = "The only source range allowed to reach the bastion SSH port"

  validation {
    condition     = can(cidrhost(var.mgmt_cidr, 0)) && var.mgmt_cidr != "0.0.0.0/0"
    error_message = "mgmt_cidr must be a valid CIDR such as 203.0.113.7/32 and must not be 0.0.0.0/0."
  }
}

variable "admin_public_key" {
  type        = string
  description = "SSH public key for the admin user (the line from your .pub file)"

  validation {
    condition     = startswith(var.admin_public_key, "ssh-")
    error_message = "admin_public_key must be a public key line that starts with ssh-, for example ssh-ed25519 AAAA..."
  }
}

variable "instance_type" {
  type        = string
  description = "EC2 instance type for every node"
  default     = "t3.micro"
}

variable "db_port" {
  type        = number
  description = "TCP port of the database (PostgreSQL default 5432)"
  default     = 5432

  validation {
    condition     = var.db_port >= 1 && var.db_port <= 65535
    error_message = "db_port must be between 1 and 65535."
  }
}

variable "log_port" {
  type        = number
  description = "TCP port where logs-01 accepts log data (syslog over TLS default 6514)"
  default     = 6514

  validation {
    condition     = var.log_port >= 1 && var.log_port <= 65535
    error_message = "log_port must be between 1 and 65535."
  }
}

variable "db_egress_lock" {
  type        = bool
  description = "Drop all outbound traffic from db except to the private network (host firewall layer)"
  default     = false
}
