# Kernel Hardening (`sysctl`) — Line-by-Line Justification (FR-25)

Applied to all four nodes via `ansible/roles/sysctl/` (`/etc/sysctl.d/99-hardening.conf`).

| Parameter | Value | Justification |
|---|---|---|
| `net.ipv4.ip_forward` | `0` | Nodes are endpoints, not IPv4 routers; prevents unintended packet forwarding between interfaces. |
| `net.ipv4.conf.all.send_redirects` | `0` | Disables sending ICMP redirects to prevent route poisoning attacks. |
| `net.ipv4.conf.default.send_redirects` | `0` | Ensures newly created interfaces also refuse to send ICMP redirects. |
| `net.ipv4.conf.all.accept_redirects` | `0` | Blocks incoming ICMP redirects that could reroute traffic through an attacker (MITM). |
| `net.ipv4.conf.default.accept_redirects` | `0` | Applies the same protection to future interfaces. |
| `net.ipv6.conf.all.accept_redirects` | `0` | Blocks incoming IPv6 ICMP redirects (prevents IPv6 MITM rerouting). |
| `net.ipv6.conf.default.accept_redirects` | `0` | Applies IPv6 redirect protection to future interfaces. |
| `net.ipv4.conf.all.accept_source_route` | `0` | Rejects IPv4 source-routed packets used to bypass firewall/routing controls. |
| `net.ipv4.conf.default.accept_source_route` | `0` | Applies IPv4 source-route blocking to future interfaces. |
| `net.ipv6.conf.all.accept_source_route` | `0` | Rejects IPv6 source-routed packets (header spoofing / firewall bypass). |
| `net.ipv6.conf.default.accept_source_route` | `0` | Applies IPv6 source-route blocking to future interfaces. |
| `net.ipv4.conf.all.rp_filter` | `1` | Strict Reverse Path Filtering drops packets with spoofed source IPv4 addresses. |
| `net.ipv4.conf.default.rp_filter` | `1` | Enables strict reverse path filtering on future interfaces. |
| `net.ipv4.tcp_syncookies` | `1` | Mitigates TCP SYN flood denial-of-service exhaustion. |
| `net.ipv4.icmp_echo_ignore_broadcasts` | `1` | Ignores broadcast ICMP echo requests (Smurf amplification mitigation). |
| `net.ipv4.icmp_ignore_bogus_error_responses` | `1` | Prevents malformed ICMP error frames from filling kernel logs. |
| `net.ipv4.conf.all.log_martians` | `1` | Logs packets with impossible/spoofed source addresses for detection. |
| `kernel.kptr_restrict` | `2` | Hides kernel symbol addresses from all users (including root), hardening against kernel exploits. |
| `kernel.dmesg_restrict` | `1` | Restricts reading kernel ring buffer (`dmesg`) to privileged users only. |
| `kernel.randomize_va_space` | `2` | Enables full ASLR (stack, heap, mmap, PIE) to raise exploit complexity. |
| `kernel.yama.ptrace_scope` | `1` | Restricts `ptrace` attachment to parent/child processes, limiting credential scraping from memory. |
| `fs.protected_hardlinks` | `1` | Prevents hardlink race/symlink-style privilege escalation in world-writable directories. |
| `fs.protected_symlinks` | `1` | Blocks following untrusted symlinks in sticky world-writable directories (e.g. `/tmp`). |
| `fs.suid_dumpable` | `0` | Disables core dumps for SUID/privileged processes so secrets are not written to disk. |
