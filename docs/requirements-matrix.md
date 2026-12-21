# Requirements Compliance Matrix (Official FR-01…FR-39)

| ID | Official Requirement (Summary) | Implementation / Evidence | Status |
|---|---|---|---|
| FR-01 | `terraform apply` from empty state creates 4 nodes, VPC, SGs | `terraform/main.tf`, Rehearsal #1 (2026-12-20) | Done |
| FR-02 | Variables with descriptions/defaults; `terraform.tfvars.example` documents all | `terraform/variables.tf`, `terraform/terraform.tfvars.example` | Done |
| FR-03 | >= 2 variables with `validation` blocks | 5 `validation` blocks in `terraform/variables.tf` | Done |
| FR-04 | Nodes created with `for_each`, not `count` | `module "node"` `for_each = local.nodes` in `terraform/main.tf` | Done |
| FR-05 | Node definition in `modules/node/`, called 4 times | `terraform/modules/node/` | Done |
| FR-06 | Remote backend with encryption at rest and locking | `terraform/bootstrap/` + S3 `encrypt = true`, `use_lockfile = true` (ADR-004) | Done |
| FR-07 | `.terraform.lock.hcl` committed; state/tfvars/.terraform ignored | `.gitignore`, tracked `terraform/.terraform.lock.hcl` | Done |
| FR-08 | `cloud-init` creates `admin`, hostname, `nftables`, firewalled before reachable | `terraform/templates/cloud-init.yaml.tftpl` | Done |
| FR-09 | `nftables` rendered per role with `templatefile()`, no hardcoded IPs | `terraform/templates/nftables-*.conf.tftpl`, `cidrhost()` | Done |
| FR-10 | Ansible hardening playbook using inventory derived from Terraform | `terraform/ansible.tf` -> `ansible/inventory/aws.ini`, `ansible/site.yml` | Done |
| FR-11 | Idempotent Ansible (`changed=0` on 2nd run) | Verified on every role (`changed=0` on all 4 nodes) | Done |
| FR-12 | `ProxyJump` via bastion; no other node accepts external SSH | `ansible/inventory/aws.ini`, SG + `nftables` (`attack-01-lateral-and-ports.txt`) | Done |
| FR-13 | Default-deny `input` and `forward` in single `inet` table (IPv4+IPv6) | `terraform/templates/nftables-*.conf.tftpl` | Done |
| FR-14 | ICMP/ICMPv6 ND & PMTU discovery permitted | `nftables-*.conf.tftpl` | Done |
| FR-15 | `bastion` SSH from `mgmt_cidr` only (internal `8888`/`51820` documented) | `nftables-bastion.conf.tftpl`, ADR-003, ADR-005 | Done |
| FR-16 | `app` SSH from bastion; 80->443 redirect & 443 public | `nftables-app.conf.tftpl`, `roles/webapp/` (`301` verified) | Done |
| FR-17 | `db` SSH from bastion, DB port from `app`, no internet / egress fails | Private subnet + SG + `db_egress_lock = true` (`attack-02-db-egress.txt`) | Done |
| FR-18 | `logs` SSH from bastion, log port from other 3 nodes | `nftables-logs.conf.tftpl` | Done |
| FR-19 | Dropped inbound packets logged with rate limiting | `limit rate 5/minute burst 10 packets log prefix "nft-drop-in: "` (`attack-01`) | Done |
| FR-20 | Rulesets survive reboot | `nftables` enabled at boot; **record reboot test in Rehearsal #2** | Pending evidence |
| FR-21 | IPv6 works end-to-end (WireGuard ULA documented in README) | `ansible/roles/wireguard/` (`fd30:30::/48`, `0.42 ms` RTT), `README.md` | Done |
| FR-22 | Hardened SSH (`PermitRootLogin no`, key-only, `AllowUsers`, `AllowTcpForwarding` bastion only) | `ansible/roles/ssh/templates/00-hardening.conf.j2` (ADR-002 explains `ops` TOTP match) | Done |
| FR-23 | Bastion login requires 2FA (TOTP) | `ansible/roles/bastion_2fa/` (`attack-03`); **1 live TOTP login in Rehearsal #2** | Done |
| FR-24 | Least-privilege `sudo` in `/etc/sudoers.d/`, no wildcards, no shell-capable binaries | `ansible/roles/sudo/templates/50-ops-least-privilege.j2` (`NOEXEC:` + `--no-pager`) | Done |
| FR-25 | `sysctl` hardening file, every line justified in docs | `ansible/roles/sysctl/`, `docs/sysctl-hardening.md` | Done |
| FR-26 | Automatic security updates enabled and demonstrably run | `ansible/roles/updates/`; **capture execution logs in Rehearsal #2** | Pending evidence |
| FR-27 | SELinux Enforcing (Rocky) / AppArmor enforcing (Ubuntu) | `ansible/roles/mac/` | Done |
| FR-28 | Web service systemd sandboxed `< 5.0` | `techno-app.service`: **`1.0 OK`**; **save output file in Rehearsal #2** | Done |
| FR-29 | AIDE initialized on every node, DB stored off-node | `ansible/roles/aide/`, `attack-04-aide-tamper.txt` | Done |
| FR-30 | TLS on `app` with CA chain + SAN, `curl` without `-k`, TLS 1.2/1.3 only | `ansible/roles/webapp/` (`curl --cacert` verified) | Done |
| FR-31 | `bastion`, `app`, `db` ship logs to `logs-01` over private network | `ansible/roles/logging/` (`rsyslog` mTLS `6514`, ADR-005) | Done |
| FR-32 | `auditd` rules for `/etc/shadow`, `/etc/sudoers*`, `sudo` exec | `ansible/roles/audit/` (`attack-03-2fa-and-privesc.txt`) | Done |
| FR-33 | Logs separated per host and survive sender reboot | `/var/log/remote/%HOSTNAME%/` (`docs/evidence/central-logs-check.txt`) | Done |
| FR-34 | DB backed up on schedule by systemd timer using `pg_dump` | `db-backup.timer`, `/usr/local/bin/pg-backup.sh` | Done |
| FR-35 | Backups stored off the DB node | `ansible/roles/backup_offnode/` -> `bastion-01:/var/backups/db/` | Done |
| FR-36 | Full restore test performed and recorded | `docs/dr-runbook.md` (**RPO = 24 h**, **RTO = 12.6 s**) | Done |
| FR-37 | CI on every PR: `fmt -check`, `validate`, `tflint`, `checkov`/`tfsec`, `terraform plan` | `.github/workflows/ci.yml` | Updated in PR #4 |
| FR-38 | Plan output posted/published where reviewer can read it | PR comment + Job Summary + uploaded artifact in `.github/workflows/ci.yml` | Updated in PR #4 |
| FR-39 | Credentials from CI secret store; zero secrets in repo/history | GitHub Secrets (`AWS_*`, `TF_*`); `git log --all -p` clean | Updated in PR #4 |
