# techno-lab — Hardened Dual-OS Infrastructure (Terraform + Ansible)

Reproducible 4-node AWS (`eu-north-1`) infrastructure spanning **Ubuntu 24.04** and **Rocky Linux 9**, automated end-to-end with Terraform and idempotent Ansible (`changed=0` on repeat runs).

## Architecture Overview
- **Public subnet (`10.30.0.0/24`)**
  - `bastion-01` (Ubuntu 24.04, `10.30.0.10` / `fd30:30::10`) — SSH jump host (`ops` with TOTP 2FA, `admin` key-only from `mgmt_cidr /32`), `tinyproxy` DNF proxy (`:8888`), off-node DB backup pull (`/var/backups/db/`).
  - `app-01` (Ubuntu 24.04, `10.30.0.11` / `fd30:30::11`) — `nginx` HTTPS (`:443`, HTTP `301`, HSTS/security headers, CA-signed cert) proxying to PostgreSQL-backed `techno-app` (`systemd-analyze security`: **`1.0 OK`**).
- **Private subnet (`10.30.1.0/24`, no internet route)**
  - `db-01` (Rocky Linux 9, `10.30.1.12` / `fd30:30::12`) — PostgreSQL (`:5432`, `scram-sha-256`), `db_egress_lock = true` (`nft-drop-out`), daily `pg_dump` timer + relative SHA-256.
  - `logs-01` (Rocky Linux 9, `10.30.1.13` / `fd30:30::13`) — centralized `rsyslog` receiver over **mTLS** (`:6514`, `/var/log/remote/<host>/`).
- **Overlay:** WireGuard full-mesh (`wg0`, UDP `51820` inside VPC) carrying deterministic **IPv6 ULA (`fd30:30::/48`)** with paired `ip6 saddr` `nftables` rules.

## Security & Audit Results (Measured)
| Control / Tool | Result | Evidence |
|---|---|---|
| **Lynis** (`bastion` / `app` / `db` / `logs`) | **74 / 76 / 79 / 78** | `docs/evidence/lynis-*.txt` |
| **OpenSCAP** (`db-01`, Rocky 9 CIS) | **67.43 / 100** (`202 pass`, `163 fail`, `36 n/a`) | `docs/evidence/openscap-db-01.txt` |
| **systemd sandbox** (`techno-app.service`) | **`1.0 OK`** (target `< 5.0`) | `ansible/roles/webapp/` |
| **Attack simulations (4/4 blocked/detected)** | Ports/lateral `nft-drop-in`, DB egress `nft-drop-out`, 2FA + `sudo`/`auditd`, AIDE tamper | `docs/evidence/attack-0*.txt` |
| **DR Restore (`pg_restore`)** | **RPO = 24 h**, **RTO = 12.6 s** | `docs/dr-runbook.md` |
| **Git secret scan (`git log --all -p`)** | **Clean (0 secrets)** | CI & manual audit |

## Prerequisites (One-Time Setup)
1. AWS credentials configured (`~/.aws/credentials`, mode `0600`) for a dedicated IAM user.
2. Copy and fill `terraform/terraform.tfvars.example` -> `terraform/terraform.tfvars` (gitignored): set `mgmt_cidr` (`<your-ip>/32`) and `admin_public_key`.
3. Bootstrap encrypted S3 remote state bucket with native locking (`use_lockfile = true`):
   ```bash
   terraform -chdir=terraform/bootstrap init
   terraform -chdir=terraform/bootstrap apply
   ```
   Copy `terraform/backend.hcl.example` -> `terraform/backend.hcl` with the output bucket name and run:
   ```bash
   terraform -chdir=terraform init -backend-config=backend.hcl
   ```

## Two-Command Deployment
```bash
# 1. Provision AWS VPC, subnets, Security Groups, 4 EC2 nodes, cloud-init nftables & Ansible inventory
terraform -chdir=terraform apply

# 2. Configure & harden all 4 nodes (wait briefly for cloud-init SSH readiness)
cd ansible && ansible all -m wait_for_connection -a "timeout=180" && ansible-playbook site.yml
```
Verify idempotency by re-running `ansible-playbook site.yml` (`changed=0` across all 4 nodes).

Verify HTTPS web app using the generated private CA:
```bash
curl --cacert ansible/artifacts/tls/ca.crt https://<app-public-ip>/health
```

## Teardown
```bash
terraform -chdir=terraform destroy
```
Keep `terraform/bootstrap/` intact to preserve the remote state bucket configuration.

## Documentation
- [Network Diagram](docs/network-diagram.md)
- [Threat Model (STRIDE)](docs/threat-model.md)
- [DR Runbook](docs/dr-runbook.md)
- [Architecture Decision Records (ADR-001…005)](docs/adr/)
- [Requirements Compliance Matrix (FR-01…FR-39)](docs/requirements-matrix.md)
- [Evidence & Scan Reports](docs/evidence/)
