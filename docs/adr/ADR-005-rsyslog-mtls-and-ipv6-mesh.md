# ADR-005: `rsyslog` mTLS (`6514`) and WireGuard IPv6 ULA Mesh (`fd30:30::/48`)

- **Status:** Accepted
- **Context:** Logs must leave nodes encrypted (`FR-31`, `FR-33`), and IPv6 must work end-to-end across the private network (`FR-21`).
- **Alternatives Considered:**
  1. *Plaintext `rsyslog` UDP/TCP `514`*: vulnerable to eavesdropping, spoofing, and silent packet loss (UDP).
  2. *`systemd-journal-remote` / `journal-upload`*: works natively with systemd, but adds heavier HTTP/PKI plumbing on mixed Ubuntu/Rocky fleets compared to standard `rsyslog` + `gtls`.
  3. *AWS native dual-stack VPC IPv6*: supported by AWS, but assigns a random `/56` prefix per VPC rebuild rather than a deterministic provider-independent ULA prefix.
- **Decision:** Use a private CA + mutual TLS `rsyslog` (`imtcp` + `gtls`, `x509/certvalid`) on TCP `6514` storing per-host files in `/var/log/remote/%HOSTNAME%/` (Ubuntu key ownership `root:syslog 0640`). Deploy a WireGuard full-mesh (`wg0`, UDP `51820` inside VPC) carrying deterministic IPv6 ULA `fd30:30::10/11/12/13` with locally generated `0600` keys and paired `ip6 saddr` `nftables` rules.
- **Consequences:** Encrypted, tamper-resistant log transport and portable end-to-end IPv6 (`0.42 ms` RTT, `ip_forward=0` preserved).
