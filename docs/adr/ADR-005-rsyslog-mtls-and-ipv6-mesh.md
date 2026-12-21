# ADR-005: `rsyslog` mTLS (`6514`) and WireGuard IPv6 ULA Mesh (`fd30:30::/48`)
- **Status:** Accepted
- **Decision:** Private CA + mutual TLS on `logs-01:6514` (`/var/log/remote/%HOSTNAME%/%PROGRAMNAME%.log`, Ubuntu key owner `root:syslog 0640`). Deploy WireGuard `wg0` (UDP `51820`) with deterministic IPv6 ULA (`fd30:30::10/11/12/13`), keys generated locally on each node (`0600`), and paired `ip6 saddr` rules in `nftables`.
- **Consequences:** Encrypted logs and cloud-portable IPv6 filtering verified at `0.42 ms` RTT (`ip_forward=0` preserved).
