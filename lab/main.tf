terraform {
  required_version = ">= 1.7"
  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}

variable "mgmt_cidr" {
  type        = string
  description = "Source range allowed to reach bastion SSH (lab: WSL address range)"
 default = "172.16.0.0/12"
  validation {
    condition     = can(cidrhost(var.mgmt_cidr, 0))
    error_message = "mgmt_cidr must be a valid CIDR, for example 203.0.113.7/32."
  }
}

variable "db_egress_lock" {
  type        = bool
  description = "Drop all outbound traffic from db except to the private network"
  default     = false
}

locals {
  roles = toset(["bastion", "app", "db", "logs"])
  template_vars = {
    mgmt_cidr       = var.mgmt_cidr
    bastion_ip      = "10.30.0.10"
    app_ip          = "10.30.0.11"
    db_ip           = "10.30.0.12"
    logs_ip         = "10.30.0.13"
    private_cidr    = "10.30.0.0/16"
    private_cidr_v6 = "fd30:30::/48"
    db_port         = 5432
    log_port        = 6514
    egress_lock     = var.db_egress_lock
  }
}

resource "local_file" "ruleset" {
  for_each = local.roles
  filename = "${path.module}/../ansible/roles/firewall/files/nftables-${each.key}.conf"
  content  = templatefile("${path.module}/../terraform/templates/nftables-${each.key}.conf.tftpl", local.template_vars)
}
