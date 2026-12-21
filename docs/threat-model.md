# Threat Model (STRIDE)

## Assets
- PostgreSQL `technoapp` (`db-01`, `10.30.1.12`)
- Off-node DB backups (`bastion-01:/var/backups/db/`)
- Centralized mTLS logs (`logs-01:/var/log/remote/`)
- Private CA, SSH keys, encrypted S3 Terraform state
- Web service (`app-01`, HTTPS `443`)

## STRIDE Matrix

| Category | Threat | Mitigation | Evidence |
|---|---|---|---|
| Spoofing | Stolen SSH key on bastion | `ops`: `publickey,keyboard-interactive` (TOTP, no `nullok`) | `docs/evidence/attack-03-2fa-and-privesc.txt` |
| Spoofing | Forged syslog traffic | mTLS `x509/certvalid` on `logs-01:6514` | `docs/evidence/central-logs-check.txt` |
| Tampering | OS file modification | AIDE off-node baseline + daily timer; AppArmor / SELinux Enforcing | `docs/evidence/attack-04-aide-tamper.txt` |
| Tampering | Altered DB backups | Relative SHA-256 verified before `pg_restore` | DR restore test (`RTO ~12.6 s`) |
| Repudiation | Denied privileged actions | `sudo` `/var/log/sudo.log` (`use_pty`) + `auditd` | `docs/evidence/attack-03-2fa-and-privesc.txt` |
| Info Disclosure | Exposed DB / plaintext logs | Private subnet, SG + `nftables` drop, mTLS `6514`, HTTPS `443`, `LoadCredential` | `docs/evidence/attack-01-lateral-and-ports.txt` |
| Info Disclosure | Secrets in git / state | `.gitignore`, AES256 S3 state + TLS-only, audited history | Secret scan clean |
| DoS | Log flood / OOM on `t3.micro` | Rate-limited drop logs (`5/min burst 10`), `1G` swapfile | `docs/evidence/attack-01-lateral-and-ports.txt` |
| Elevation of Priv | Compromised web app | `systemd-analyze security` **`1.0 OK`**, `DynamicUser`, `IPAddressAllow` | `webapp` verification |
| Elevation of Priv | DB exfiltration to Internet | No IGW route + SG VPC-only + `db_egress_lock = true` | `docs/evidence/attack-02-db-egress.txt` |

## Residual Risks
- `admin` uses `NOPASSWD:ALL` for non-interactive Ansible, restricted by key-only auth + `mgmt_cidr /32` (ADR-002).
- Self-managed CA requires trusting `ca.crt`; production would use ACME/Let's Encrypt.
- Single AZ (`eu-north-1a`) within student budget.
