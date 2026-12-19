provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project   = "techno-lab"
      ManagedBy = "terraform"
    }
  }
}

data "aws_availability_zones" "available" {
  state = "available"
}

data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

data "aws_ami" "rocky" {
  most_recent = true
  owners      = ["792107900819"] # Rocky Enterprise Software Foundation

  filter {
    name   = "name"
    values = ["Rocky-9-EC2-Base-9.*.x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

locals {
  az = data.aws_availability_zones.available.names[0]

  subnet_ids = {
    public  = aws_subnet.public.id
    private = aws_subnet.private.id
  }

  sg_ids = {
    bastion = aws_security_group.bastion.id
    app     = aws_security_group.app.id
    db      = aws_security_group.db.id
    logs    = aws_security_group.logs.id
  }

  # The Terraform key of each node is also its role (bastion, app, db, logs).
  nodes = {
    bastion = {
      hostname   = "bastion-01"
      os         = "ubuntu"
      subnet     = "public"
      private_ip = cidrhost(var.public_subnet_cidr, 10)
      public     = true
    }
    app = {
      hostname   = "app-01"
      os         = "ubuntu"
      subnet     = "public"
      private_ip = cidrhost(var.public_subnet_cidr, 11)
      public     = true
    }
    db = {
      hostname   = "db-01"
      os         = "rocky"
      subnet     = "private"
      private_ip = cidrhost(var.private_subnet_cidr, 12)
      public     = false
    }
    logs = {
      hostname   = "logs-01"
      os         = "rocky"
      subnet     = "private"
      private_ip = cidrhost(var.private_subnet_cidr, 13)
      public     = false
    }
  }

  os = {
    ubuntu = {
      ami           = data.aws_ami.ubuntu.id
      nft_conf_path = "/etc/nftables.conf"
    }
    rocky = {
      ami           = data.aws_ami.rocky.id
      nft_conf_path = "/etc/sysconfig/nftables.conf"
    }
  }

  # Every address in the firewall rules comes from here, nothing is hard-coded in the templates.
  nft_vars = {
    mgmt_cidr       = var.mgmt_cidr
    bastion_ip      = local.nodes.bastion.private_ip
    app_ip          = local.nodes.app.private_ip
    db_ip           = local.nodes.db.private_ip
    logs_ip         = local.nodes.logs.private_ip
    private_cidr    = var.vpc_cidr
    private_cidr_v6 = "fd30:30::/48"
    bastion_ip6     = "fd30:30::10"
    app_ip6         = "fd30:30::11"
    db_ip6          = "fd30:30::12"
    logs_ip6        = "fd30:30::13"
    db_port         = var.db_port
    log_port        = var.log_port
    egress_lock     = var.db_egress_lock
  }

  # Nodes without internet access (db, logs) cannot install packages at boot.
  user_data = {
    for key, node in local.nodes : key => templatefile("${path.module}/templates/cloud-init.yaml.tftpl", {
      hostname         = node.hostname
      admin_public_key = var.admin_public_key
      nft_conf_path    = local.os[node.os].nft_conf_path
      ruleset          = templatefile("${path.module}/templates/nftables-${key}.conf.tftpl", local.nft_vars)
      install_packages = node.public
    })
  }
}

# ---------- network ----------

resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "${var.name_prefix}-vpc"
  }
}

resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${var.name_prefix}-igw"
  }
}

resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.public_subnet_cidr
  availability_zone       = local.az
  map_public_ip_on_launch = false

  tags = {
    Name = "${var.name_prefix}-public"
  }
}

resource "aws_subnet" "private" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.private_subnet_cidr
  availability_zone       = local.az
  map_public_ip_on_launch = false

  tags = {
    Name = "${var.name_prefix}-private"
  }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.main.id
  }

  tags = {
    Name = "${var.name_prefix}-public"
  }
}

# The private route table has only the local route: no way out to the internet.
resource "aws_route_table" "private" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${var.name_prefix}-private"
  }
}

resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table_association" "private" {
  subnet_id      = aws_subnet.private.id
  route_table_id = aws_route_table.private.id
}

# ---------- provider-level firewall (security groups) ----------

resource "aws_security_group" "bastion" {
  name        = "${var.name_prefix}-bastion"
  description = "bastion: SSH from mgmt_cidr only"
  vpc_id      = aws_vpc.main.id
}

resource "aws_vpc_security_group_ingress_rule" "bastion_ssh" {
  security_group_id = aws_security_group.bastion.id
  cidr_ipv4         = var.mgmt_cidr
  ip_protocol       = "tcp"
  from_port         = 22
  to_port           = 22
  description       = "SSH from the management range"
}

resource "aws_vpc_security_group_ingress_rule" "bastion_proxy" {
  for_each = {
    db   = aws_security_group.db.id
    logs = aws_security_group.logs.id
  }

  security_group_id            = aws_security_group.bastion.id
  referenced_security_group_id = each.value
  ip_protocol                  = "tcp"
  from_port                    = 8888
  to_port                      = 8888
  description                  = "DNF proxy from ${each.key}"
}

resource "aws_vpc_security_group_egress_rule" "bastion_all" {
  security_group_id = aws_security_group.bastion.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
  description       = "Allow all outbound"
}

resource "aws_security_group" "app" {
  name        = "${var.name_prefix}-app"
  description = "app: SSH from bastion, HTTP and HTTPS from anywhere"
  vpc_id      = aws_vpc.main.id
}

resource "aws_vpc_security_group_ingress_rule" "app_ssh_from_bastion" {
  security_group_id            = aws_security_group.app.id
  referenced_security_group_id = aws_security_group.bastion.id
  ip_protocol                  = "tcp"
  from_port                    = 22
  to_port                      = 22
  description                  = "SSH from the bastion"
}

resource "aws_vpc_security_group_ingress_rule" "app_http" {
  security_group_id = aws_security_group.app.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
  description       = "HTTP (redirects to HTTPS)"
}

resource "aws_vpc_security_group_ingress_rule" "app_https" {
  security_group_id = aws_security_group.app.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
  description       = "HTTPS"
}

resource "aws_vpc_security_group_egress_rule" "app_all" {
  security_group_id = aws_security_group.app.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
  description       = "Allow all outbound"
}

resource "aws_security_group" "db" {
  name        = "${var.name_prefix}-db"
  description = "db: SSH from bastion, database port from app, outbound to the VPC only"
  vpc_id      = aws_vpc.main.id
}

resource "aws_vpc_security_group_ingress_rule" "db_ssh_from_bastion" {
  security_group_id            = aws_security_group.db.id
  referenced_security_group_id = aws_security_group.bastion.id
  ip_protocol                  = "tcp"
  from_port                    = 22
  to_port                      = 22
  description                  = "SSH from the bastion"
}

resource "aws_vpc_security_group_ingress_rule" "db_port_from_app" {
  security_group_id            = aws_security_group.db.id
  referenced_security_group_id = aws_security_group.app.id
  ip_protocol                  = "tcp"
  from_port                    = var.db_port
  to_port                      = var.db_port
  description                  = "Database port from app"
}

resource "aws_vpc_security_group_egress_rule" "db_vpc_only" {
  security_group_id = aws_security_group.db.id
  cidr_ipv4         = var.vpc_cidr
  ip_protocol       = "-1"
  description       = "Outbound to the private network only"
}

resource "aws_security_group" "logs" {
  name        = "${var.name_prefix}-logs"
  description = "logs: SSH from bastion, log ingest from the other nodes, outbound to the VPC only"
  vpc_id      = aws_vpc.main.id
}

resource "aws_vpc_security_group_ingress_rule" "logs_ssh_from_bastion" {
  security_group_id            = aws_security_group.logs.id
  referenced_security_group_id = aws_security_group.bastion.id
  ip_protocol                  = "tcp"
  from_port                    = 22
  to_port                      = 22
  description                  = "SSH from the bastion"
}

resource "aws_vpc_security_group_ingress_rule" "logs_ingest" {
  for_each = {
    bastion = aws_security_group.bastion.id
    app     = aws_security_group.app.id
    db      = aws_security_group.db.id
  }

  security_group_id            = aws_security_group.logs.id
  referenced_security_group_id = each.value
  ip_protocol                  = "tcp"
  from_port                    = var.log_port
  to_port                      = var.log_port
  description                  = "Log ingest from ${each.key}"
}

resource "aws_vpc_security_group_egress_rule" "logs_vpc_only" {
  security_group_id = aws_security_group.logs.id
  cidr_ipv4         = var.vpc_cidr
  ip_protocol       = "-1"
  description       = "Outbound to the private network only"
}

resource "aws_vpc_security_group_ingress_rule" "wg_mesh" {
  for_each = local.sg_ids

  security_group_id = each.value
  cidr_ipv4         = var.vpc_cidr
  ip_protocol       = "udp"
  from_port         = 51820
  to_port           = 51820
  description       = "WireGuard IPv6 ULA mesh (FR-21) within VPC"
}

# ---------- nodes ----------

resource "aws_key_pair" "admin" {
  key_name   = "${var.name_prefix}-admin"
  public_key = var.admin_public_key
}

module "node" {
  source   = "./modules/node"
  for_each = local.nodes

  hostname           = each.value.hostname
  role               = each.key
  ami_id             = local.os[each.value.os].ami
  instance_type      = var.instance_type
  subnet_id          = local.subnet_ids[each.value.subnet]
  private_ip         = each.value.private_ip
  security_group_ids = [local.sg_ids[each.key]]
  key_name           = aws_key_pair.admin.key_name
  public             = each.value.public
  user_data          = local.user_data[each.key]
}
