# Network Diagram

AWS `eu-north-1` | VPC `10.30.0.0/16` | WireGuard IPv6 ULA `fd30:30::/48`

```text
                           Internet
                 +-------------+-------------+
                 |                           |
        TCP 22   | (mgmt_cidr /32 only)      | TCP 80 (301->443)
                 |                           | TCP 443 (TLS 1.2/1.3, CA)
                 v                           v
  +------------------------------+  +------------------------------+
  | Public Subnet 10.30.0.0/24   |  |  app-01 (Ubuntu 24.04)       |
  |  bastion-01 (Ubuntu 24.04)   |  |  10.30.0.11 / fd30:30::11    |
  |  10.30.0.10 / fd30:30::10    |--|  nginx :443 -> 127.0.0.1:8080|
  |  SSH (ops=2FA, admin=key)    |22|  techno-app (sandbox 1.0 OK) |
  |  tinyproxy :8888 (DNF proxy) |  |  AppArmor enforcing          |
  |  /var/backups/db (pull)      |  +------------------------------+
  +------------------------------+            | TCP 5432
     |          |           |                 v
     | SSH 22   | SSH 22    | TCP 6514  +------------------------------+
     v          |           |  (mTLS)   | Private Subnet 10.30.1.0/24  |
  +----------+  |           |           | (NO internet route!)         |
  | logs-01  |<-+-----------+           |  db-01 (Rocky Linux 9)       |
  | Rocky 9  |                          |  10.30.1.12 / fd30:30::12    |
  | .1.13    |                          |  PostgreSQL :5432            |
  | ::13     |<-------------------------|  db_egress_lock = true       |
  | rsyslog  |   TCP 6514 (mTLS)        |  pg_dump daily timer         |
  +----------+                          |  SELinux Enforcing           |
                                        +------------------------------+
  WireGuard full-mesh UDP 51820 (fd30:30::/48) inside VPC only
```

| Source | Destination | Port | Purpose |
|---|---|---|---|
| `mgmt_cidr /32` | `bastion-01` | `22/tcp` | SSH (`ops` = TOTP 2FA, `admin` = key-only) |
| Internet | `app-01` | `80/tcp`, `443/tcp` | HTTP 301 -> HTTPS web app |
| `bastion-01` | `app-01`, `db-01`, `logs-01` | `22/tcp` | ProxyJump, Ansible, backup pull |
| `app-01` | `db-01` | `5432/tcp` | PostgreSQL (`scram-sha-256`) |
| `bastion-01`, `app-01`, `db-01` | `logs-01` | `6514/tcp` | `rsyslog` mTLS |
| `db-01`, `logs-01` | `bastion-01` | `8888/tcp` | `tinyproxy` (ADR-003) |
| VPC `10.30.0.0/16` | All nodes | `51820/udp` | WireGuard IPv6 ULA mesh (FR-21) |
