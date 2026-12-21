# ADR-003: Offline Package Management via Bastion `tinyproxy`
- **Status:** Accepted
- **Decision:** Keep private subnet (`db-01`, `logs-01`) without any internet route (`FR-17`). Run `tinyproxy` on `bastion-01` (`10.30.0.10:8888`, allowed only from `10.30.1.0/24`) and set `proxy=http://10.30.0.10:8888` in `/etc/dnf/dnf.conf` on Rocky nodes.
- **Consequences:** Direct internet egress from `db-01` stays blocked at VPC, SG, and host `nftables` (`db_egress_lock = true`, logging `nft-drop-out:`) while `dnf` installs and security updates work.
