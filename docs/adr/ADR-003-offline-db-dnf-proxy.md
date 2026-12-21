# ADR-003: Offline Package Management via Bastion `tinyproxy`

- **Status:** Accepted
- **Context:** Private nodes (`db-01`, `logs-01`) must have no route to the internet (`FR-17`), yet Ansible must install PostgreSQL, `rsyslog-gnutls`, `audit`, `aide`, `wireguard-tools`, and security updates (`dnf-automatic`).
- **Alternatives Considered:**
  1. *AWS NAT Gateway*: incurs continuous hourly cost and gives private nodes broad outbound HTTP/HTTPS access, weakening the strict offline posture.
  2. *Local RPM mirror hosted on `bastion-01`*: requires large disk storage, periodic `reposync`, and manual maintenance for BaseOS/AppStream/EPEL.
  3. *Pre-built golden AMIs (Packer)*: speeds boot, but adds a separate build pipeline and still does not deliver ongoing `dnf-automatic` security updates (`FR-26`).
- **Decision:** Run `tinyproxy` on `bastion-01` bound strictly to `10.30.0.10:8888`, allowing only `10.30.1.0/24` (AWS SG + `nftables` IPv4/IPv6). Set `proxy=http://10.30.0.10:8888` in `/etc/dnf/dnf.conf` on Rocky nodes.
- **Consequences:** Direct internet egress from `db-01` remains blocked at VPC, SG, and host `nftables` (`db_egress_lock = true`, logging `nft-drop-out:`) while `dnf` installs and security updates succeed cleanly.
